# BullyModern installer for Bully: Scholarship Edition (Steam, Windows)
# Run INSTALL.bat (or: powershell -ExecutionPolicy Bypass -File install.ps1 [-GameDir "path"])
param([string]$GameDir = "")
$ErrorActionPreference = "Stop"
$here = Split-Path -Parent $MyInvocation.MyCommand.Path

function Find-Game {
    $roots = @()
    foreach ($k in "HKCU:\Software\Valve\Steam", "HKLM:\SOFTWARE\WOW6432Node\Valve\Steam") {
        try {
            $p = (Get-ItemProperty $k -ErrorAction Stop)
            if ($p.SteamPath) { $roots += $p.SteamPath }
            if ($p.InstallPath) { $roots += $p.InstallPath }
        } catch {}
    }
    $libs = @()
    foreach ($r in $roots | Select-Object -Unique) {
        $libs += $r
        $vdf = Join-Path $r "steamapps\libraryfolders.vdf"
        if (Test-Path $vdf) {
            foreach ($m in [regex]::Matches((Get-Content $vdf -Raw), '"path"\s+"([^"]+)"')) {
                $libs += ($m.Groups[1].Value -replace '\\\\', '\')
            }
        }
    }
    foreach ($l in $libs | Select-Object -Unique) {
        $d = Join-Path $l "steamapps\common\Bully Scholarship Edition"
        if (Test-Path (Join-Path $d "Bully.exe")) { return $d }
    }
    return $null
}

function Apply-Patch([string]$orig, [string]$patch, [string]$out) {
    $p = [IO.File]::ReadAllBytes($patch)
    if ([Text.Encoding]::ASCII.GetString($p, 0, 8) -ne "BMPATCH1") { throw "bad patch file $patch" }
    $size = [BitConverter]::ToUInt32($p, 8)
    $origHash = -join ($p[12..43] | ForEach-Object { $_.ToString("x2") })
    $newHash = -join ($p[44..75] | ForEach-Object { $_.ToString("x2") })
    $count = [BitConverter]::ToUInt32($p, 76)
    $data = [IO.File]::ReadAllBytes($orig)
    $sha = [Security.Cryptography.SHA256]::Create()
    $h = -join ($sha.ComputeHash($data) | ForEach-Object { $_.ToString("x2") })
    if ($h -eq $newHash) { [IO.File]::WriteAllBytes($out, $data); return $true }  # already patched
    if ($data.Length -ne $size -or $h -ne $origHash) { return $false }           # unknown version of the file
    $pos = 80
    for ($i = 0; $i -lt $count; $i++) {
        $off = [BitConverter]::ToUInt32($p, $pos); $len = [BitConverter]::ToUInt32($p, $pos + 4); $pos += 8
        [Array]::Copy($p, $pos, $data, $off, $len); $pos += $len
    }
    $h = -join ($sha.ComputeHash($data) | ForEach-Object { $_.ToString("x2") })
    if ($h -ne $newHash) { return $false }
    [IO.File]::WriteAllBytes($out, $data)
    return $true
}

Write-Host "=== BullyModern installer ===" -ForegroundColor Cyan
if (-not $GameDir) { $GameDir = Find-Game }
if (-not $GameDir -or -not (Test-Path (Join-Path $GameDir "Bully.exe"))) {
    $GameDir = Read-Host "Couldn't find Bully automatically. Paste your 'Bully Scholarship Edition' folder path"
}
if (-not (Test-Path (Join-Path $GameDir "Bully.exe"))) { Write-Host "Bully.exe not found in '$GameDir'." -ForegroundColor Red; exit 1 }
if (Get-Process Bully -ErrorAction SilentlyContinue) { Write-Host "Please close Bully first." -ForegroundColor Red; exit 1 }
Write-Host "Game folder: $GameDir"

# requirements
if (-not (Test-Path (Join-Path $GameDir "derpy_script_loader.asi"))) {
    Write-Host "WARNING: Derpy's Script Loader (DSL 7+) is not installed - the in-game menu, first person, cheats and" -ForegroundColor Yellow
    Write-Host "         vehicles need it. The controller fix and button icons work without it. See README.md." -ForegroundColor Yellow
}

# 1. files
Copy-Item (Join-Path $here "files\*") $GameDir -Recurse -Force
Write-Host "Installed mod files (controller DLL, BullyModern scripts, launcher, DXVK/ReShade presets)."

# 1b. road and path map for waypoint directions (built from YOUR game files)
Write-Host "Building the waypoint road map (about 10 seconds)..."
try {
    $nav = Join-Path $GameDir "_derpy_script_loader\scripts\BullyModern\nav_data.lua"
    & (Join-Path $here "build_nav.ps1") -Game $GameDir -Out $nav
    Write-Host "Waypoint road map built."
} catch {
    Write-Host "Waypoint road map skipped ($($_.Exception.Message)). Waypoints will point straight at the target instead." -ForegroundColor Yellow
}

# 1c. the town map behind the minimap and the map page (built from YOUR game files)
Write-Host "Building the map picture..."
try {
    & (Join-Path $here "build_map.ps1") -Game $GameDir -Out (Join-Path $GameDir "_derpy_script_loader\scripts\BullyModern\town_map.png")
    Write-Host "Map picture built."
} catch {
    Write-Host "Map picture skipped ($($_.Exception.Message)). The map shows the roads only." -ForegroundColor Yellow
}

# 1d. the rooms downstairs in the boys' dorm (built from YOUR game files; loaded by Bully Modloader)
if (Get-ChildItem $GameDir -Filter 'modloader*.asi') {
    try {
        & (Join-Path $here "build_dorm.ps1") -Game $GameDir | Out-Null
        Write-Host "Dorm rooms opened."
    } catch {
        Write-Host "Dorm rooms skipped ($($_.Exception.Message))." -ForegroundColor Yellow
    }
} else {
    Write-Host "Dorm rooms skipped: they need Bully Modloader (modloader_bully.asi)." -ForegroundColor Yellow
}

# 2. PlayStation button icons (built from YOUR game files; originals kept as .xbox)
$icons = @(@{ f = "TXD\HUDElems.nft"; p = "icons\HUDElems.bmpatch" }, @{ f = "Graphics\UISkinFull.dds"; p = "icons\UISkinFull.bmpatch" })
$iconsOk = $true
foreach ($i in $icons) {
    $live = Join-Path $GameDir $i.f
    $xbox = "$live.xbox"; $ps = "$live.ps"
    if (-not (Test-Path $xbox)) { Copy-Item $live $xbox }
    if (-not (Apply-Patch $xbox (Join-Path $here $i.p) $ps)) { $iconsOk = $false }
}
if ($iconsOk) {
    foreach ($i in $icons) { $live = Join-Path $GameDir $i.f; Copy-Item "$live.ps" $live -Force }
    Set-Content -Path (Join-Path $GameDir "button_icons.current") -Value "ps" -NoNewline -Encoding ascii
    Write-Host "PlayStation button icons installed (switch to Xbox icons any time: menu > Controller > Button icons)."
} else {
    Write-Host "Button icons skipped: your game's texture files are a different version than expected." -ForegroundColor Yellow
}

# 3. Bully's hidden 'Enable XInput' controller setting (needed for the PS controller fix)
$cs = Join-Path ([Environment]::GetFolderPath("MyDocuments")) "Bully Scholarship Edition\ControllerSettings"
if (Test-Path $cs) {
    $b = [IO.File]::ReadAllBytes($cs)
    if ($b.Length -gt 0xA8 -and $b[0xA8] -ne 1) {
        if (-not (Test-Path "$cs.bullymodern.bak")) { Copy-Item $cs "$cs.bullymodern.bak" }
        $b[0xA8] = 1; [IO.File]::WriteAllBytes($cs, $b)
        Write-Host "Enabled XInput in Bully's controller settings (backup: ControllerSettings.bullymodern.bak)."
    }
} else {
    Write-Host "Note: start Bully once, then run this installer again so it can enable XInput controller support." -ForegroundColor Yellow
}

Write-Host ""
Write-Host "Done! Two last things:" -ForegroundColor Green
Write-Host " - Steam > Bully > Properties > Controller: set 'Disable Steam Input' (the mod handles PS4/PS5 pads itself)."
Write-Host " - Optional: run_launcher.bat in the game folder for graphics settings (needs Python 3)."
Write-Host " - Optional: add_downloads.ps1 adds the HD textures and console audio mods from your own downloads (see README.md)."
