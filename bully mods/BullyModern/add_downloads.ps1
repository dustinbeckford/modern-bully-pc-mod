# Adds two big Bully mods from YOUR OWN downloads, without overwriting a single game file:
#   BullyAudioPatch (console-quality sound)      -> plugins\ and update\audio
#   BULLY ULTIMATE EDITION PACK (HD textures)    -> modloader\UltimateHD and update\TXD
#                                                   and its 1080p films -> update\Movies
# The "4K Upscaled Pre-Rendered Cutscenes" films are left out on purpose: at 3840x2160 the game stops on the
# legal text and never reaches its menu. The 1080p films work.
# Nothing from those mods ships with BullyModern; get them from their own pages first.
# Use:   powershell -ExecutionPolicy Bypass -File add_downloads.ps1 [-Game <folder>] [-Downloads <folder>] [-Temp <folder>]
# Undo:  the same with -Remove
param([string]$Game='', [string]$Downloads="$env:USERPROFILE\Downloads", [string]$Temp='', [switch]$Remove)
$ErrorActionPreference='Stop'
if(-not $Game){
  $roots=@((Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue).SteamPath)
  $vdf=if($roots[0]){Join-Path $roots[0] 'steamapps\libraryfolders.vdf'}
  if($vdf -and (Test-Path $vdf)){ $roots+=[regex]::Matches((Get-Content $vdf -Raw),'"path"\s+"([^"]+)"') | ForEach-Object { $_.Groups[1].Value -replace '\\\\','\' } }
  $Game=$roots | Where-Object {$_} | ForEach-Object { Join-Path $_ 'steamapps\common\Bully Scholarship Edition' } | Where-Object { Test-Path (Join-Path $_ 'Bully.exe') } | Select-Object -First 1
}
if(-not $Game -or -not (Test-Path (Join-Path $Game 'Bully.exe'))){ throw 'Bully.exe not found. Give the game folder with -Game "..."' }
if(Get-Process Bully -ErrorAction SilentlyContinue){ throw 'Close the game first.' }
$list=Join-Path $Game 'bullymodern_downloads.txt'      # every file this script added
if($Remove){
  if(-not (Test-Path $list)){ 'Nothing to remove.'; return }
  $n=0; foreach($f in Get-Content $list){ $p=Join-Path $Game $f; if($f -and (Test-Path -LiteralPath $p)){ Remove-Item -LiteralPath $p -Force; $n++ } }
  Remove-Item $list; "Removed $n files. The original game files were never changed."; return
}
$added=New-Object Collections.Generic.HashSet[string]([StringComparer]::OrdinalIgnoreCase)
if(Test-Path $list){ Get-Content $list | ForEach-Object { [void]$added.Add($_) } }
function Save-List { [IO.File]::WriteAllLines($list,[string[]]($added | Sort-Object)) }
# moves a file in, unless something we did not add is already there
function Add-File([string]$from,[string]$rel){
  $to=Join-Path $Game $rel
  if((Test-Path -LiteralPath $to) -and -not $added.Contains($rel)){ "  kept yours: $rel"; return }
  [void](New-Item -ItemType Directory -Force (Split-Path $to)); Copy-Item -LiteralPath $from $to -Force; [void]$added.Add($rel)
}
$tar=Join-Path $env:SystemRoot 'System32\tar.exe'
if(-not $Temp){ $Temp=Join-Path (Split-Path $Game) '_bully_unpack' }
function Open-Archive([string]$pattern,[string]$name,[string[]]$only=@()){
  $a=Get-ChildItem -LiteralPath $Downloads -File | Where-Object { $_.Name -like $pattern -and $_.Extension -in '.7z','.zip' } | Sort-Object LastWriteTime -Descending | Select-Object -First 1
  if(-not $a){ return $null }
  $d=Join-Path $Temp $name
  if(Test-Path $d){ Remove-Item $d -Recurse -Force }
  [void](New-Item -ItemType Directory -Force $d); Write-Host "Unpacking $($a.Name) ..."
  & $tar -xf $a.FullName -C $d @only
  if($LASTEXITCODE){ throw "Could not unpack $($a.Name): is the download complete?" }
  $d
}
$loader=[version]((Get-Item (Join-Path $Game 'dinput8.dll') -ErrorAction SilentlyContinue).VersionInfo.FileVersion -replace '[^\d.]','' -replace '^$','0.0')
$done=@()

# --- sound ---
$d=Open-Archive 'BullyAudioPatch*' 'audio'
if($d){
  if($loader -lt [version]'10.0'){
    $dll=Join-Path $Game 'dinput8.dll'
    if((Test-Path $dll) -and -not (Test-Path "$dll.before_audio")){ Copy-Item $dll "$dll.before_audio" }
    Copy-Item (Join-Path $d 'dinput8.dll') $dll -Force; '  updated the ASI loader (the old one is kept as dinput8.dll.before_audio)'
  }
  foreach($f in Get-ChildItem (Join-Path $d 'plugins'),(Join-Path $d 'update') -Recurse -File){ Add-File $f.FullName $f.FullName.Substring($d.Length+1) }
  Save-List; $done+='console-quality sound'; Remove-Item $d -Recurse -Force
}

# --- HD textures: only what the pack improves. Its copies of the game, its old fixes and its broken World.dir stay out ---
$d=Open-Archive 'BULLY ULTIMATE EDITION PACK*' 'ultimate' @('Stream/World.img','Stream/World.dir','TXD','Movies/RockStar.wmv','Movies/AttractMode.wmv')
if($d){
  foreach($f in Get-ChildItem (Join-Path $d 'TXD') -Recurse -File -Include *.nft,*.txd){
    $rel=$f.FullName.Substring($d.Length+1); $o=Join-Path $Game $rel
    if($f.Name -ne 'HUDElems.nft' -and (Test-Path $o) -and (Get-Item $o).Length -ne $f.Length){ Add-File $f.FullName "update\$rel" }
  }
  function Read-Dir([string]$p){ $b=[IO.File]::ReadAllBytes($p); $h=@{}
    for($k=0;$k -lt $b.Length;$k+=32){ $h[([Text.Encoding]::ASCII.GetString($b,$k+8,24) -split "`0")[0]]=@([BitConverter]::ToUInt32($b,$k),[BitConverter]::ToUInt32($b,$k+4)) }; $h }
  $old=Read-Dir (Join-Path $Game 'Stream\World.dir'); $new=Read-Dir (Join-Path $d 'Stream\World.dir'); $n=0
  $s=[IO.File]::OpenRead((Join-Path $d 'Stream\World.img'))
  try{ foreach($k in $new.Keys){
    if($k -notlike '*.nft' -or -not $old.ContainsKey($k) -or $old[$k][1] -eq $new[$k][1]){ continue }
    $rel="modloader\UltimateHD\Stream\World.img\$k"; $to=Join-Path $Game $rel; [void](New-Item -ItemType Directory -Force (Split-Path $to))
    $b=New-Object byte[] ($new[$k][1]*2048); [void]$s.Seek([int64]$new[$k][0]*2048,'Begin'); $q=0
    while($q -lt $b.Length){ $r=$s.Read($b,$q,$b.Length-$q); if(-not $r){ throw "World.img ends early at $k" }; $q+=$r }
    [IO.File]::WriteAllBytes($to,$b); [void]$added.Add($rel); $n++
  } } finally { $s.Close() }
  foreach($f in Get-ChildItem (Join-Path $d 'Movies') -Filter *.wmv){ Add-File $f.FullName "update\Movies\$($f.Name)" }
  Save-List; Remove-Item $d -Recurse -Force
  if(Get-ChildItem $Game -Filter 'modloader*.asi'){ $done+="HD textures ($n world files, menus, loading screens)" }
  else { $done+='HD menus and loading screens'; '  The HD map and posters need "Bully Modloader" as well (modloader_bully.asi).' }
}

if((Test-Path $Temp) -and -not (Get-ChildItem $Temp)){ Remove-Item $Temp }
if($done){ 'Added: '+($done -join ', ') } else { "Neither of the two downloads was found in $Downloads" }
'To undo: run this again with -Remove'
