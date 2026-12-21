using System;
using System.Diagnostics;
using System.IO;
using UnityEditor;
using UnityEngine;

public static class CraftBuild
{
    [MenuItem("Star Smuggler/Build Mac Game")]
    public static void Build()
    {
        string project = Path.GetDirectoryName(Application.dataPath);
        var start = new ProcessStartInfo("/bin/sh", "build_support/build_mac.sh")
        {
            WorkingDirectory = project,
            UseShellExecute = false
        };
        using (Process process = Process.Start(start))
        {
            process.WaitForExit();
            if (process.ExitCode != 0)
                throw new InvalidOperationException("Godot export failed with exit code " + process.ExitCode);
        }
        UnityEngine.Debug.Log("Built Star Smuggler at Build/Game.app");
    }
}
