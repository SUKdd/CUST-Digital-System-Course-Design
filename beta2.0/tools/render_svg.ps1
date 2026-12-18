# Render digital_clock.bdf to a clean SVG preview (used by README / report).
# Reads geometry from the BDF itself and from the *.bsf symbol files.
$ErrorActionPreference = 'Stop'
$dir = Split-Path -Parent $PSScriptRoot
$bdf = [IO.File]::ReadAllText((Join-Path $dir 'digital_clock.bdf'))
$outFile = Join-Path $dir 'docs\top_schematic.svg'

function Esc([string]$s) { return $s.Replace('&','&amp;').Replace('<','&lt;').Replace('>','&gt;').Replace('"','&quot;') }

$bsfCache = @{}
function Get-Bsf([string]$ent) {
  if ($bsfCache.ContainsKey($ent)) { return $bsfCache[$ent] }
  $txt = [IO.File]::ReadAllText((Join-Path $dir "$ent.bsf"))
  $box = [regex]::Match($txt, '\(rectangle \(rect (\d+) (\d+) (\d+) (\d+)\)')
  $ports = @()
  foreach ($pm in [regex]::Matches($txt, '(?s)\(port\s+\(pt (\d+) (\d+)\)\s+\((input|output)\)\s+\(text "[^"]+"\s+\(rect \d+ \d+ \d+ \d+\)[^\r\n]*\r?\n\s*\(text "([^"]+)"\s+\(rect (\d+) (\d+) (\d+) (\d+)\)')) {
    $ports += @{ x = [int]$pm.Groups[1].Value; y = [int]$pm.Groups[2].Value; dir = $pm.Groups[3].Value; name = $pm.Groups[4].Value; tx1 = [int]$pm.Groups[5].Value; ty1 = [int]$pm.Groups[6].Value; tx2 = [int]$pm.Groups[7].Value; ty2 = [int]$pm.Groups[8].Value }
  }
  $info = @{ box = @{ x1 = [int]$box.Groups[1].Value; y1 = [int]$box.Groups[2].Value; x2 = [int]$box.Groups[3].Value; y2 = [int]$box.Groups[4].Value }; ports = $ports }
  $bsfCache[$ent] = $info
  return $info
}

$W = 2576; $H = 900
$svg = New-Object System.Text.StringBuilder
[void]$svg.AppendLine("<svg xmlns='http://www.w3.org/2000/svg' width='$W' height='$H' viewBox='0 0 $W $H' font-family='Consolas, &#39;Microsoft YaHei&#39;, Arial, sans-serif'>")
[void]$svg.AppendLine("<rect x='0' y='0' width='$W' height='$H' fill='#ffffff'/>")
[void]$svg.AppendLine("<text x='20' y='26' font-size='16' font-weight='bold' fill='#123'>多功能电子时钟 beta2.0 —— 顶层原理图（digital_clock.bdf）</text>")

# ---- net stubs + labels ----
$connRx = [regex]'(?s)\(connector\r?\n\t\(text "([^"]+)" \(rect (\d+) (\d+) (\d+) (\d+)\)[^\r\n]*\r?\n\t\(pt (\d+) (\d+)\)\r?\n\t\(pt (\d+) (\d+)\)(\r?\n\t\(bus\))?\r?\n\)'
foreach ($m in $connRx.Matches($bdf)) {
  $name = $m.Groups[1].Value
  $tx1 = [int]$m.Groups[2].Value; $ty1 = [int]$m.Groups[3].Value; $tx2 = [int]$m.Groups[4].Value; $ty2 = [int]$m.Groups[5].Value
  $x1 = [int]$m.Groups[6].Value; $y1 = [int]$m.Groups[7].Value
  $x2 = [int]$m.Groups[8].Value; $y2 = [int]$m.Groups[9].Value
  $isBus = $m.Groups[10].Success
  $col = if ($isBus) { '#0b4fa8' } else { '#1b7a2f' }
  $sw = if ($isBus) { 2.2 } else { 1.2 }
  [void]$svg.AppendLine("<line x1='$x1' y1='$y1' x2='$x2' y2='$y2' stroke='$col' stroke-width='$sw'/>")
  [void]$svg.AppendLine("<text x='$tx1' y='$($ty2-2)' font-size='11' fill='#0b3d6e'>$(Esc $name)</text>")
}

# ---- top-level pins ----
$pinRx = [regex]'(?s)\(pin\r?\n\t\((input|output)\)\r?\n\t\(rect (\d+) (\d+) (\d+) (\d+)\)\r?\n\t\(text "(INPUT|OUTPUT)"[^\r\n]*\r?\n\t\(text "([^"]+)"'
foreach ($m in $pinRx.Matches($bdf)) {
  $isIn = $m.Groups[1].Value -eq 'input'
  $x1 = [int]$m.Groups[2].Value; $y1 = [int]$m.Groups[3].Value
  $x2 = [int]$m.Groups[4].Value; $y2 = [int]$m.Groups[5].Value
  $nm = $m.Groups[6].Value
  $fill = if ($isIn) { '#fff3c4' } else { '#d9f2d0' }
  [void]$svg.AppendLine("<rect x='$x1' y='$y1' width='$($x2-$x1)' height='$($y2-$y1)' fill='$fill' stroke='#555' stroke-width='1'/>")
  if ($isIn) {
    [void]$svg.AppendLine("<text x='$($x2-6)' y='$($y1+12)' font-size='11' text-anchor='end' fill='#333'>$(Esc $nm)</text><text x='$($x1+5)' y='$($y1+11)' font-size='8' fill='#777'>IN</text>")
  } else {
    [void]$svg.AppendLine("<text x='$($x1+6)' y='$($y1+12)' font-size='11' fill='#333'>$(Esc $nm)</text><text x='$($x2-5)' y='$($y1+11)' font-size='8' text-anchor='end' fill='#777'>OUT</text>")
  }
}

# ---- module symbols ----
$symRx = [regex]'(?s)\(symbol\r?\n\t\(rect (\d+) (\d+) (\d+) (\d+)\)\r?\n\t\(text "([^"]+)"[^\r\n]*\r?\n\t\(text "([^"]+)"\s+\(rect (\d+) (\d+) (\d+) (\d+)\)'
foreach ($m in $symRx.Matches($bdf)) {
  $ax = [int]$m.Groups[1].Value; $ay = [int]$m.Groups[2].Value
  $ent = $m.Groups[5].Value; $inst = $m.Groups[6].Value
  $ix1 = [int]$m.Groups[7].Value; $iy1 = [int]$m.Groups[8].Value; $ix2 = [int]$m.Groups[9].Value; $iy2 = [int]$m.Groups[10].Value
  $info = Get-Bsf $ent
  $bx1 = $ax + $info.box.x1; $by1 = $ay + $info.box.y1; $bx2 = $ax + $info.box.x2; $by2 = $ay + $info.box.y2
  [void]$svg.AppendLine("<rect x='$bx1' y='$by1' width='$($bx2-$bx1)' height='$($by2-$by1)' rx='3' fill='#fffdf0' stroke='#2b3a55' stroke-width='1.5'/>")
  [void]$svg.AppendLine("<text x='$($ax+5)' y='$($ay+11)' font-size='12' font-weight='bold' fill='#111'>$(Esc $ent)</text>")
  [void]$svg.AppendLine("<text x='$($ax+$ix1)' y='$($ay+$iy2-1)' font-size='10' font-style='italic' fill='#666'>$(Esc $inst)</text>")
  foreach ($p in $info.ports) {
    $px = $ax + $p.x; $py = $ay + $p.y
    $lw = if ($p.name -match '\[') { 2 } else { 1 }
    if ($p.dir -eq 'input') {
      [void]$svg.AppendLine("<line x1='$px' y1='$py' x2='$bx1' y2='$py' stroke='#2b3a55' stroke-width='$lw'/>")
      [void]$svg.AppendLine("<text x='$($bx1+5)' y='$($py+4)' font-size='10' fill='#204'>$(Esc $p.name)</text>")
    } else {
      [void]$svg.AppendLine("<line x1='$bx2' y1='$py' x2='$px' y2='$py' stroke='#2b3a55' stroke-width='$lw'/>")
      [void]$svg.AppendLine("<text x='$($bx2-5)' y='$($py+4)' font-size='10' text-anchor='end' fill='#204'>$(Esc $p.name)</text>")
    }
  }
}

[void]$svg.AppendLine('</svg>')
[IO.File]::WriteAllText($outFile, $svg.ToString(), (New-Object System.Text.UTF8Encoding($false)))
Write-Host "Wrote $outFile ($((Get-Item $outFile).Length) bytes)"
