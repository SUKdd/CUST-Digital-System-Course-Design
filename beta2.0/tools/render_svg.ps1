# 把 digital_clock.bdf 渲染为 SVG 预览图（用于 README / 报告参考）
$ErrorActionPreference = 'Stop'
$dir = Split-Path -Parent $PSScriptRoot
$bdf = [IO.File]::ReadAllText((Join-Path $dir 'digital_clock.bdf'))
$outFile = Join-Path $dir 'docs\top_schematic.svg'

function Esc([string]$s) { return $s.Replace('&','&amp;').Replace('<','&lt;').Replace('>','&gt;').Replace('"','&quot;') }

$svg = New-Object System.Text.StringBuilder
$W = 1600; $H = 760
[void]$svg.AppendLine("<svg xmlns='http://www.w3.org/2000/svg' width='$W' height='$H' viewBox='0 0 $W $H' font-family='Consolas, &#39;Microsoft YaHei&#39;, Arial, sans-serif'>")
[void]$svg.AppendLine("<rect x='0' y='0' width='$W' height='$H' fill='#ffffff'/>")
[void]$svg.AppendLine("<text x='20' y='26' font-size='16' font-weight='bold' fill='#123'>多功能电子时钟 beta2.0 —— 顶层原理图（digital_clock.bdf，Quartus 自动生成的等效视图）</text>")

# ---- 连接线（同名网络导线）----
$connRx = [regex]'(?s)\(connector\r?\n\t\(text "([^"]+)"[^\r\n]*\r?\n\t\(pt (\d+) (\d+)\)\r?\n\t\(pt (\d+) (\d+)\)(\r?\n\t\(bus\))?\r?\n\)'
foreach ($m in $connRx.Matches($bdf)) {
  $name = $m.Groups[1].Value
  $x1 = [int]$m.Groups[2].Value; $y1 = [int]$m.Groups[3].Value
  $x2 = [int]$m.Groups[4].Value; $y2 = [int]$m.Groups[5].Value
  $isBus = $m.Groups[6].Success
  $w = if ($isBus) { 2.2 } else { 1.2 }
  $col = if ($isBus) { '#0b4fa8' } else { '#1b7a2f' }
  [void]$svg.AppendLine("<line x1='$x1' y1='$y1' x2='$x2' y2='$y2' stroke='$col' stroke-width='$w'/>")
  $lx = [Math]::Min($x1, $x2) + 2
  $ly = [Math]::Min($y1, $y2) - 4
  [void]$svg.AppendLine("<text x='$lx' y='$ly' font-size='10' fill='#0b3d6e'>$(Esc $name)</text>")
}

# ---- 引脚 ----
$pinRx = [regex]'(?s)\(pin\r?\n\t\((input|output)\)\r?\n\t\(rect (\d+) (\d+) (\d+) (\d+)\)\r?\n\t\(text "(INPUT|OUTPUT)"[^\r\n]*\r?\n\t\(text "([^"]+)"'
foreach ($m in $pinRx.Matches($bdf)) {
  $isIn = $m.Groups[1].Value -eq 'input'
  $x1 = [int]$m.Groups[2].Value; $y1 = [int]$m.Groups[3].Value
  $x2 = [int]$m.Groups[4].Value; $y2 = [int]$m.Groups[5].Value
  $nm = $m.Groups[6].Value
  $isBus = $nm -match '\['
  $fill = if ($isIn) { '#fff3c4' } else { '#d9f2d0' }
  [void]$svg.AppendLine("<rect x='$x1' y='$y1' width='$($x2-$x1)' height='$($y2-$y1)' fill='$fill' stroke='#555' stroke-width='1'/>")
  $txt = if ($isIn) {
    "<text x='$($x2-6)' y='$($y1+11)' font-size='11' text-anchor='end' fill='#333'>$(Esc $nm)</text><text x='$($x1+5)' y='$($y1+10)' font-size='8' fill='#777'>IN</text>"
  } else {
    "<text x='$($x1+6)' y='$($y1+11)' font-size='11' fill='#333'>$(Esc $nm)</text><text x='$($x2-5)' y='$($y1+10)' font-size='8' text-anchor='end' fill='#777'>OUT</text>"
  }
  [void]$svg.AppendLine($txt)
}

# ---- 符号实例 ----
$symRx = [regex]'(?s)\(symbol\r?\n\t\(rect (\d+) (\d+) (\d+) (\d+)\)\r?\n\t\(text "([^"]+)"[^\r\n]*\r?\n\t\(text "([^"]+)"'
$portRx = [regex]'(?s)\(port\r?\n\t\t\(pt (\d+) (\d+)\)\r?\n\t\t\((input|output)\)\r?\n\t\t\(text "([^"]+)"[^\r\n]*\r?\n\t\t\(text "[^"]+"[^\r\n]*\r?\n\t\t\(line[^\r\n]*line_width (\d+)'
foreach ($m in $symRx.Matches($bdf)) {
  $ax = [int]$m.Groups[1].Value; $ay = [int]$m.Groups[2].Value
  $ex = [int]$m.Groups[3].Value; $ey = [int]$m.Groups[4].Value
  $ent = $m.Groups[5].Value; $inst = $m.Groups[6].Value
  $bx1 = $ax + 16; $by1 = $ay + 16; $bx2 = $ex - 16; $by2 = $ey - 16
  [void]$svg.AppendLine("<rect x='$bx1' y='$by1' width='$($bx2-$bx1)' height='$($by2-$by1)' rx='3' fill='#fffdf0' stroke='#2b3a55' stroke-width='1.5'/>")
  [void]$svg.AppendLine("<text x='$($bx1+5)' y='$($by1+13)' font-size='12' font-weight='bold' fill='#111'>$(Esc $ent)</text>")
  [void]$svg.AppendLine("<text x='$($bx1+6)' y='$($by2-4)' font-size='9' fill='#666' font-style='italic'>$(Esc $inst)</text>")
  foreach ($p in $portRx.Matches($m.Value)) {
    $px = $bx1 + [int]$p.Groups[1].Value   # bsf 局部 pt 相对外框(16,16)，box 左上为外框+16 → 相对 box 即 pt-16+16 = pt
    $py = $by1 + [int]$p.Groups[2].Value
    $dir = $p.Groups[3].Value
    $pname = $p.Groups[4].Value
    $lw = [int]$p.Groups[5].Value
    if ($dir -eq 'input') {
      # 端口坐标相对外框：pt(0,y) → 绝对 ax+0, ay+y
      $absx = $ax + [int]$p.Groups[1].Value; $absy = $ay + [int]$p.Groups[2].Value
      [void]$svg.AppendLine("<line x1='$absx' y1='$absy' x2='$bx1' y2='$absy' stroke='#2b3a55' stroke-width='$(if($lw -eq 3){2}else{1})'/>")
      [void]$svg.AppendLine("<text x='$($bx1+5)' y='$($absy+4)' font-size='10' fill='#204'>$(Esc $pname)</text>")
    } else {
      $absx = $ax + [int]$p.Groups[1].Value; $absy = $ay + [int]$p.Groups[2].Value
      [void]$svg.AppendLine("<line x1='$bx2' y1='$absy' x2='$absx' y2='$absy' stroke='#2b3a55' stroke-width='$(if($lw -eq 3){2}else{1})'/>")
      [void]$svg.AppendLine("<text x='$($bx2-5)' y='$($absy+4)' font-size='10' text-anchor='end' fill='#204'>$(Esc $pname)</text>")
    }
  }
}

[void]$svg.AppendLine("</svg>")
[IO.File]::WriteAllText($outFile, $svg.ToString(), (New-Object System.Text.UTF8Encoding($false)))
"Wrote $outFile ($((Get-Item $outFile).Length) bytes)"
