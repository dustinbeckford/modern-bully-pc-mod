# BullyModern uninstaller - restores the original game files
param([string]$GameDir = "")
$ErrorActionPreference = "Stop"
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
if (-not $GameDir) {
    . {
        $script = Get-Content (Join-Path $here "install.ps1") -Raw
        $fn = [regex]::Match($script, '(?s)function Find-Game \{.*?\n\}').Value
        Invoke-Expression $fn
    }
    $GameDir = Find-Game
}
if (-not $GameDir -or -not (Test-Path (Join-Path $GameDir "Bully.exe"))) { $GameDir = Read-Host "Paste your 'Bully Scholarship Edition' folder path" }
if (-not (Test-Path (Join-Path $GameDir "Bully.exe"))) { Write-Host "Bully.exe not found." -ForegroundColor Red; exit 1 }
if (Get-Process Bully -ErrorAction SilentlyContinue) { Write-Host "Please close Bully first." -ForegroundColor Red; exit 1 }

foreach ($f in "TXD\HUDElems.nft", "Graphics\UISkinFull.dds") {
    $live = Join-Path $GameDir $f
    if (Test-Path "$live.xbox") { Copy-Item "$live.xbox" $live -Force; Remove-Item "$live.xbox", "$live.ps" -ErrorAction SilentlyContinue }
}
foreach ($f in "xinput1_3.dll", "xinput_ps.log", "button_icons.current", "bully_modern_launcher.py", "run_launcher.bat", "BullyModern_ReShade.ini") {
    Remove-Item (Join-Path $GameDir $f) -ErrorAction SilentlyContinue
}
Remove-Item (Join-Path $GameDir "_derpy_script_loader\scripts\BullyModern") -Recurse -ErrorAction SilentlyContinue
& (Join-Path $here "build_dorm.ps1") -Game $GameDir -Remove
$cs = Join-Path ([Environment]::GetFolderPath("MyDocuments")) "Bully Scholarship Edition\ControllerSettings"
if (Test-Path "$cs.bullymodern.bak") { Copy-Item "$cs.bullymodern.bak" $cs -Force; Remove-Item "$cs.bullymodern.bak" }
Write-Host "BullyModern removed. (dxvk.conf was left in place; delete it too if you remove DXVK.)" -ForegroundColor Green
