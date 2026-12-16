# Builds nav_data.lua (the road/path network used by the waypoint system) from the game's own
# Config\GRIDS.DAT. Run by the installer, so no game data has to be shipped with the mod.
param([Parameter(Mandatory=$true)][string]$Game, [Parameter(Mandatory=$true)][string]$Out)
$ErrorActionPreference = 'Stop'
$inv = [Globalization.CultureInfo]::InvariantCulture
$src = Join-Path $Game 'Config\GRIDS.DAT'
if (-not (Test-Path -LiteralPath $src)) { throw "Config\GRIDS.DAT not found in $Game" }

$nodes = New-Object System.Collections.ArrayList   # each: @(x, y, z, road)
$links = @{}                                        # "grid:linkid" -> list of node indexes
$road = 0; $cur = -1
foreach ($line in [IO.File]::ReadAllLines($src)) {
    $t = $line.Trim()
    if ($t -eq 'PEDGRID') { $road = 0; $cur = -1 }
    elseif ($t -eq 'CARGRID') { $road = 1; $cur = -1 }
    elseif ($t -eq 'LINK') { $cur = -1 }            # link blocks repeat data the nodes already have
    elseif ($t.StartsWith('Position ')) {
        $p = $t.Substring(9).Split(',')
        $cur = $nodes.Add(@([double]::Parse($p[0], $inv), [double]::Parse($p[1], $inv), [double]::Parse($p[2], $inv), $road))
    }
    elseif ($cur -ge 0 -and $t.StartsWith('LINKID ')) {
        $k = "$road`:" + $t.Substring(7)
        if (-not $links.ContainsKey($k)) { $links[$k] = New-Object System.Collections.ArrayList }
        [void]$links[$k].Add($cur)
    }
}
if ($nodes.Count -lt 100) { throw 'GRIDS.DAT could not be read (unexpected format)' }

$edges = New-Object System.Collections.ArrayList   # each: @(a, b, kind)  kind 1 = real link, 2 = join
foreach ($v in $links.Values) { if ($v.Count -eq 2) { [void]$edges.Add(@($v[0], $v[1], 1)) } }

# join footpaths to the nearest road node so one route can use both
for ($i = 0; $i -lt $nodes.Count; $i++) {
    $n = $nodes[$i]
    if ($n[3] -ne 0) { continue }
    $best = -1; $bd = 22.0 * 22.0
    for ($j = 0; $j -lt $nodes.Count; $j++) {
        $m = $nodes[$j]
        if ($m[3] -ne 1) { continue }
        $dx = $n[0] - $m[0]; if ($dx -gt 22 -or $dx -lt -22) { continue }
        $dy = $n[1] - $m[1]; $dz = $n[2] - $m[2]
        $d = $dx * $dx + $dy * $dy
        if ($d -lt $bd -and $dz -lt 4 -and $dz -gt -4) { $bd = $d; $best = $j }
    }
    if ($best -ge 0) { [void]$edges.Add(@($i, $best, 2)) }
}

# outdoor footpath islands (e.g. around the gym) that still touch nothing: join the closest pair
$parent = New-Object int[] $nodes.Count
for ($i = 0; $i -lt $nodes.Count; $i++) { $parent[$i] = $i }
function Root([int]$a) { while ($parent[$a] -ne $a) { $a = $parent[$a] }; return $a }
foreach ($e in $edges) { $a = Root $e[0]; $b = Root $e[1]; if ($a -ne $b) { $parent[$a] = $b } }
$outdoor = @(for ($i = 0; $i -lt $nodes.Count; $i++) { if ($nodes[$i][0] -gt -135) { $i } })
$main = Root ($outdoor | Where-Object { $nodes[$_][3] -eq 1 } | Select-Object -First 1)
while ($true) {
    $groups = @{}
    foreach ($i in $outdoor) { $r = Root $i; if (-not $groups.ContainsKey($r)) { $groups[$r] = New-Object System.Collections.ArrayList }; [void]$groups[$r].Add($i) }
    $main = Root $main
    $bd = 60.0 * 60.0; $pa = -1; $pb = -1
    foreach ($g in $groups.Keys) {
        if ($g -eq $main) { continue }
        foreach ($i in $groups[$g]) { foreach ($j in $groups[$main]) {
            $dx = $nodes[$i][0] - $nodes[$j][0]; if ($dx -gt 60 -or $dx -lt -60) { continue }
            $dy = $nodes[$i][1] - $nodes[$j][1]; $d = $dx * $dx + $dy * $dy
            if ($d -lt $bd) { $bd = $d; $pa = $i; $pb = $j }
        } }
    }
    if ($pa -lt 0) { break }
    [void]$edges.Add(@($pa, $pb, 2))
    $parent[(Root $pa)] = Root $pb
}

$sb = New-Object Text.StringBuilder
[void]$sb.Append("-- generated from Config\GRIDS.DAT by build_nav.ps1 - do not edit`n")
[void]$sb.Append("-- NAV_NODES: {x, y, z, road}   NAV_EDGES: {a, b, kind} (1 = path/road, 2 = join)`nNAV_NODES = {`n")
foreach ($n in $nodes) { [void]$sb.Append([string]::Format($inv, "{{{0:0.0},{1:0.0},{2:0.0},{3}}},`n", $n[0], $n[1], $n[2], $n[3])) }
[void]$sb.Append("}`nNAV_EDGES = {`n")
foreach ($e in $edges) { [void]$sb.Append([string]::Format($inv, "{{{0},{1},{2}}},`n", ($e[0] + 1), ($e[1] + 1), $e[2])) }
[void]$sb.Append("}`n")
[IO.File]::WriteAllText($Out, $sb.ToString(), (New-Object Text.ASCIIEncoding))
Write-Output ("Road network: {0} nodes, {1} links" -f $nodes.Count, $edges.Count)
