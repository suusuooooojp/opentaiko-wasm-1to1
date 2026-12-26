<#
.SYNOPSIS
    Sync all 47 animation folders of "01 - Miku-chan" from the single master library "Miku_All".
.DESCRIPTION
    Edit sprites ONLY inside "Miku_All" (01_Dance_Right .. 08_Balloon), then run this script:
        powershell -NoProfile -ExecutionPolicy Bypass -File ".\Miku_All\sync_from_master.ps1"
    It automatically propagates every change to all gameplay, menu, title, result, tower,
    kusudama (composited at offset +270,+171 onto 1214x646), and balloon folders!
#>

$masterDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$charaDir  = Split-Path -Parent $masterDir

function Sync-Exact($srcSub, $dstRel, [int[]]$indices = $null) {
    $src = Join-Path $masterDir $srcSub
    $dst = Join-Path $charaDir $dstRel
    New-Item -ItemType Directory -Force -Path $dst | Out-Null
    Remove-Item "$dst\*.png" -Force -ErrorAction SilentlyContinue
    if ($null -eq $indices) {
        Copy-Item "$src\*.png" $dst -Force
    } else {
        for ($i = 0; $i -lt $indices.Length; $i++) {
            Copy-Item (Join-Path $src "$($indices[$i]).png") (Join-Path $dst "$i.png") -Force
        }
    }
    $cnt = (Get-ChildItem "$dst\*.png").Count
    Write-Host ("  SYNC {0,-28} <- {1,-22} ({2,2}f)" -f $dstRel, $srcSub, $cnt)
}

Write-Host "=== SYNCING 01 - Miku-chan FROM Miku_All ==="

# 1. Dance Right (0..5 Normal, 0..6 Clear with wink)
foreach ($d in @("Normal","Menu_Loop","Menu_Wait","Title_Normal","Result_Normal","Tower_Char\Standing","Tower_Char\Running")) {
    Sync-Exact "01_Dance_Right" $d @(0,1,2,3,4,5)
}
foreach ($d in @("Clear","Clear_Max","Result_Clear","Tower_Char\Climbing")) {
    Sync-Exact "01_Dance_Right" $d
}

# 2. GoGo Dance (16f)
foreach ($d in @("GoGo","GoGo_Max")) {
    Sync-Exact "02_GoGo_Dance" $d
}

# 3. Jump / 10combo (16f)
foreach ($d in @("10combo","Clearin","Menu_Select","Menu_Start","Title_Entry","Tower_Char\Clear")) {
    Sync-Exact "03_Jump_10Combo" $d
}

# 4. Spin 360 (24f, 9 poses)
foreach ($d in @("10combo_Max","Cleared","GoGoStart","GoGoStart_Clear","GoGoStart_Max","Soulin")) {
    Sync-Exact "04_Spin_360" $d
}

# 5. Sad Loop (16f)
foreach ($d in @("Failed","Miss","MissDown","Result_Failed","Tower_Char\Climbing_Tired","Tower_Char\Fail","Tower_Char\Running_Tired","Tower_Char\Standing_Tired")) {
    Sync-Exact "05_Sad_Loop" $d
}

# 6. Sad In (12f)
foreach ($d in @("ClearOut","SoulOut","MissIn","MissDownIn","Result_Failed_In")) {
    Sync-Exact "06_Sad_In" $d
}

# 7. Return (16f)
foreach ($d in @("Return","Tower_Char\Clear_Tired")) {
    Sync-Exact "07_Return" $d
}

# 8. Balloon (1214x646)
Sync-Exact "08_Balloon\Breaking" "Balloon_Breaking"
Sync-Exact "08_Balloon\Broke"    "Balloon_Broke"
Sync-Exact "08_Balloon\Miss"     "Balloon_Miss"

# 9. Kusudama (composite 675x345 masters onto 1214x646 at exact offset +270, +171)
$code = @"
using System;
using System.IO;
using System.Linq;
using System.Drawing;
using System.Drawing.Imaging;
using System.Drawing.Drawing2D;

public class KusudamaSyncer {
    public static void BuildKusudama(string srcDir, string dstDir, int maxCount, bool applyJumpArc) {
        Directory.CreateDirectory(dstDir);
        foreach (var old in Directory.GetFiles(dstDir, "*.png")) File.Delete(old);
        var files = Directory.GetFiles(srcDir, "*.png")
            .OrderBy(f => int.Parse(Path.GetFileNameWithoutExtension(f))).ToArray();
        int n = (maxCount > 0 && maxCount < files.Length) ? maxCount : files.Length;
        double[,] jumpArc = new double[,] {
            { 0.990, 1.000, -14.0 }, { 1.015, 1.015, -29.0 }, { 1.045, 1.035, -41.0 },
            { 1.072, 1.055, -50.0 }, { 1.092, 1.075, -56.0 }, { 1.092, 1.075, -56.0 },
            { 1.072, 1.055, -48.0 }, { 1.045, 1.035, -35.0 }, { 1.020, 1.015, -18.0 },
            { 1.000, 0.990,   0.0 }
        };
        for (int i = 0; i < n; i++) {
            using (var src = new Bitmap(files[i]))
            using (var dst = new Bitmap(1214, 646, PixelFormat.Format32bppArgb))
            using (var g = Graphics.FromImage(dst)) {
                g.Clear(Color.Transparent);
                g.CompositingMode = CompositingMode.SourceCopy;
                if (applyJumpArc && i < 10) {
                    g.InterpolationMode = InterpolationMode.HighQualityBicubic;
                    double sx = jumpArc[i, 0], sy = jumpArc[i, 1], dy = jumpArc[i, 2];
                    double sw = src.Width * sx, sh = src.Height * sy;
                    // Pivot around jump center-bottom (337, 296) -> placed at (270+337, 171+296+dy)
                    float dx = (float)(270.0 + 337.0 - 337.0 * sx);
                    float y0 = (float)(171.0 + 296.0 + dy - 296.0 * sy);
                    g.DrawImage(src, dx, y0, (float)sw, (float)sh);
                } else {
                    g.InterpolationMode = InterpolationMode.NearestNeighbor;
                    g.DrawImage(src, 270, 171, src.Width, src.Height);
                }
                dst.Save(Path.Combine(dstDir, i + ".png"), ImageFormat.Png);
            }
        }
        Console.WriteLine(string.Format("  KUSU {0,-28} <- {1,-22} ({2,2}f on 1214x646)", Path.GetFileName(dstDir), Path.GetFileName(srcDir), n));
    }
}
"@
Add-Type -TypeDefinition $code -ReferencedAssemblies "System.Drawing"
[KusudamaSyncer]::BuildKusudama((Join-Path $masterDir "01_Dance_Right"),  (Join-Path $charaDir "Kusudama_Idle"),     6, $false)
[KusudamaSyncer]::BuildKusudama((Join-Path $masterDir "01_Dance_Right"),  (Join-Path $charaDir "Kusudama_Breaking"), 7, $false)
[KusudamaSyncer]::BuildKusudama((Join-Path $masterDir "03_Jump_10Combo"), (Join-Path $charaDir "Kusudama_Broke"),    0, $true)
[KusudamaSyncer]::BuildKusudama((Join-Path $masterDir "05_Sad_Loop"),     (Join-Path $charaDir "Kusudama_Miss"),     0, $false)

Write-Host "=== SYNC COMPLETE ==="
