"""Build and smoke-test one native Star Smuggler package on a CI runner."""

import hashlib
import json
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parents[1]
ENGINE = "4.7.2-stable"
BASE = f"https://github.com/godotengine/godot-builds/releases/download/{ENGINE}"
# From the official release's SHA512-SUMS.txt.
HASHES = {
    "export_templates.tpz": "ca4d71c4d7b81dfc15d1a98baa07534aa95b03fdda78a0075b06672e1648d2e5f40980c9adc28d23e1b92e732ee7bf3461997aa804af74ec2fcd7a93ccb84079",
    "linux.x86_64.zip": "9aa00f7a605200940bce3027a567b782f49bd8e940dd06ae9e987bd65aee1b1467edd56ed84fcdcbdd44354bf613bdbb4e5d2913e925850368e150c59ed54c65",
    "macos.universal.zip": "38aa16e5bba2083941fc5b3e54be0089bd4cc35e32415f5b9fd9a8a6a7b9818255d44532ea8ef94b5aef56c4b407c2d634fa4f657e4ebe681ebbf59b7bac69ca",
    "win64.exe.zip": "83decd58fdf67b9d657958a1ae6bf1929c20785315a81effe245874cdc57acb709bf868e00778a96984338c1b29dafdb453c6847747694621c6ecf5da2259993",
}
# Preset, editor suffix, template, export name
TARGETS = {
    "darwin": ("macOS", "macos.universal", "macos.zip", "Star Smuggler.app"),
    "linux": ("Linux", "linux.x86_64", "linux_release.x86_64", "StarSmuggler"),
    "win32": ("Windows Desktop", "win64.exe", "windows_release_x86_64.exe", "StarSmuggler.exe"),
}


def run(*args, **kwargs):
    subprocess.run(args, check=True, timeout=600, **kwargs)


def download(path, url, digest):
    run("curl", "-fsSL", "--retry", "3", "-o", path, url)
    checksum = hashlib.sha512() if len(digest) == 128 else hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            checksum.update(chunk)
    if checksum.hexdigest() != digest:
        raise ValueError(f"Checksum mismatch for {path.name}")
    return path


def godot_file(work, suffix):
    filename = f"Godot_v{ENGINE}_{suffix}"
    return download(work / filename, f"{BASE}/{filename}", HASHES[suffix])


def editor(work):
    suffix = TARGETS[sys.platform][1]
    archive = godot_file(work, suffix + ".zip")
    if sys.platform == "darwin":
        run("ditto", "-x", "-k", archive, work)
        return work / "Godot.app/Contents/MacOS/Godot"
    with zipfile.ZipFile(archive) as bundle:
        bundle.extractall(work)
    executable = archive.with_suffix("")
    executable.chmod(0o755)
    return executable


def check_tag(tag):
    number = r"(?:0|[1-9][0-9]*)"
    if not re.fullmatch(rf"v{number}\.{number}\.{number}(?:-[0-9A-Za-z-]+(?:\.[0-9A-Za-z-]+)*)?", tag):
        raise ValueError("Expected a version tag such as v1.0.1 or v1.1.0-rc.1")
    for filename, key in [(".cz.toml", "version"), ("project.godot", "config/version"),
                          ("export_presets.cfg", "application/short_version"),
                          ("export_presets.cfg", "application/version")]:
        values = re.findall(rf'^{key} *= *"([^"]+)"', (ROOT / filename).read_text(), re.M)
        if values != [tag[1:]]:
            raise ValueError(f"{filename} {key} {values} does not match {tag}")


def export(work, godot, templates, tag, target):
    preset, _, template, name = TARGETS[target]
    with zipfile.ZipFile(templates) as bundle:
        release = Path(bundle.extract("templates/" + template, work))
    project = work / "project"
    project.mkdir()
    for item in ["project.godot", "Bridge.tscn", "mechanics.json"]:
        shutil.copy2(ROOT / item, project)
    for item in ["content", "scripts", "data", "native"]:
        shutil.copytree(ROOT / item, project / item)

    # Keep the full version in Godot. Native bundle metadata needs numeric fields.
    version = tag[1:].split("-")[0]
    presets = (ROOT / "export_presets.cfg").read_text().replace(
        'custom_template/release=""', f'custom_template/release="{release.as_posix()}"'
    ).replace(f'="{tag[1:]}"', f'="{version}"')
    presets = presets.replace("[preset.1.options]", f'''[preset.1.options]
application/file_version="{version}.0"
application/product_version="{version}.0"''')
    (project / "export_presets.cfg").write_text(presets)
    game = work / "payload" / name
    game.parent.mkdir()
    command = [godot, "--headless", "--path", project]
    run(*command, "--import")
    run(*command, "--export-release", preset, game)
    return game


def smoke_test(executable, work):
    report = work / "self-test.json"
    run(executable, "--headless", "--self-test", report.as_posix(), cwd=work)
    steps = json.loads(report.read_text())["steps"]
    if not steps or not all(step["passed"] for step in steps):
        raise ValueError(steps)
    print(f"{len(steps)} packaged game checks passed")


def mac_package(game, work, prefix):
    output = work / f"{prefix}-macOS-universal.dmg"
    (game.parent / "Applications").symlink_to("/Applications")
    # hdiutil's automatic sizing can exhaust the image during the copy.
    # Reserve space for filesystem metadata and temporary files before compression.
    payload_bytes = sum(path.stat().st_size for path in game.rglob("*") if path.is_file())
    mib = 1024 * 1024
    size_mib = (payload_bytes + mib - 1) // mib + 128
    run("hdiutil", "create", "-volname", "Star Smuggler", "-srcfolder", game.parent,
        "-size", f"{size_mib}m", "-format", "UDZO", output)
    mount = work / "mounted"
    run("hdiutil", "attach", "-readonly", "-nobrowse", "-mountpoint", mount, output)
    try:
        app = mount / game.name
        run("codesign", "--verify", "--deep", "--strict", app)
        executable = app / "Contents/MacOS/Star Smuggler"
        for binary in (executable, app / "Contents/Frameworks/libcapture_focus.dylib"):
            archs = subprocess.check_output(["lipo", "-archs", binary], text=True).split()
            if not {"arm64", "x86_64"}.issubset(archs):
                raise ValueError(f"Expected a universal binary, found {archs} in {binary}")
        smoke_test(executable, work)
    finally:
        run("hdiutil", "detach", mount)
    return output


def windows_package(game, work, prefix, version):
    package = download(work / "inno.zip",
                       "https://api.nuget.org/v3-flatcontainer/tools.innosetup/6.4.3/tools.innosetup.6.4.3.nupkg",
                       "9d67a2b1155ca5bc825475ceb907aa357c5feb42e474cfd5347eddeef5ad92a5")
    with zipfile.ZipFile(package) as archive:
        archive.extractall(work)
    compiler = work / "tools/ISCC.exe"
    name = f"{prefix}-Windows-x64-Setup"
    run(compiler, f"/DGameVersion={version}", f"/DPayload={game.parent}",
        f"/O{work}", f"/F{name}", ROOT / "build_support/windows.iss")
    output = work / (name + ".exe")
    installed = work / "installed"
    run(output, "/VERYSILENT", "/SUPPRESSMSGBOXES", "/NORESTART", f"/DIR={installed}")
    try:
        smoke_test(installed / game.name, work)
    finally:
        run(installed / "unins000.exe", "/VERYSILENT", "/NORESTART")
    return output


def linux_package(game, work, prefix):
    output = work / f"{prefix}-Linux-x64.AppImage"
    appdir = game.parent
    game.chmod(0o755)
    (appdir / "AppRun").symlink_to(game.name)
    shutil.copy2(ROOT / "content/UI/iconShip.png", appdir / "starsmuggler.png")
    (appdir / "starsmuggler.desktop").write_text("""[Desktop Entry]
Type=Application
Name=Star Smuggler
Exec=StarSmuggler
Icon=starsmuggler
Categories=Game;
Terminal=false
""")
    # Release 13 includes its own runtime. Extract both images to avoid requiring FUSE.
    tool = download(work / "appimagetool",
                    "https://github.com/AppImage/AppImageKit/releases/download/13/obsolete-appimagetool-x86_64.AppImage",
                    "df3baf5ca5facbecfc2f3fa6713c29ab9cefa8fd8c1eac5d283b79cab33e4acb")
    tool.chmod(0o755)
    run(tool, "--appimage-extract", cwd=work, stdout=subprocess.DEVNULL)
    run(work / "squashfs-root/AppRun", appdir, output, cwd=work)
    extracted = work / "extracted"
    extracted.mkdir()
    run(output, "--appimage-extract", cwd=extracted, stdout=subprocess.DEVNULL)
    smoke_test(extracted / "squashfs-root/AppRun", work)
    return output


def main(work, ref):
    if ref == "test":
        run(editor(work), "--headless", "--path", ROOT, "--script", "res://tests/economy_check.gd", "--", work.as_posix())
        return
    check_tag(ref)
    game = export(work, editor(work), godot_file(work, "export_templates.tpz"), ref, sys.platform)
    prefix = f"StarSmuggler-{ref}"
    if sys.platform == "darwin":
        output = mac_package(game, work, prefix)
    elif sys.platform == "win32":
        output = windows_package(game, work, prefix, ref[1:])
    else:
        output = linux_package(game, work, prefix)
    destination = ROOT / "Build/releases"
    destination.mkdir(parents=True, exist_ok=True)
    shutil.copy2(output, destination)
    if sys.platform == "win32":
        shutil.make_archive(str(destination / f"{prefix}-Windows-x64-Portable"), "zip", game.parent)


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as tmp:
        main(Path(tmp), sys.argv[1])
