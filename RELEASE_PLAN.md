# Star Smuggler release automation

Use GitHub Actions to test pull requests and deliver installable packages through GitHub Releases when a version tag is pushed.

## In scope

- Run `tests/economy_check.gd` on pull requests without exporting or packaging the game.
- Start Commitizen and Godot at `1.0.0`. Have Commitizen update the game and package versions together and create tags using the existing `v$version` format. The next patch bump creates `v1.0.1`.
- Build installers on version tag pushes and publish them to the matching public GitHub Release.
- Deliver a universal macOS DMG, a Windows x64 installer and a Linux x64 AppImage. Add Windows and Linux export presets alongside the macOS preset.
- Document public installation and release steps. Preserve the asset inventory and bundled font license.

## Approved workflow

Use Godot 4.7.2 with matching release templates. See [Publishing a release](BUILDING.md#publishing-a-release) for the commands.

| Event | Expected result |
| --- | --- |
| Pull request opened or updated | Run the headless test script with read-only permissions. Skip exports and packaging. |
| Push `v1.0.1` | Verify the version, run tests, package and smoke-test all three targets, then publish the complete set together. |
| Invalid version, mismatched metadata or failed check | Publish nothing. |

Limit release write access to the publishing job. Use ad hoc signing on macOS and an unsigned Windows installer. Document platform warnings.
