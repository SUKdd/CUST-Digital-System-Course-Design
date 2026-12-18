# Generate beta2.0 top-level schematic digital_clock.bdf (Quartus Block Diagram File, graphic 1.4)
# Layout: 4 module columns + pin columns; short wire stubs with net-name text placed in the gaps
# so that labels never overlap block symbols / pin names / each other.
$ErrorActionPreference = 'Stop'
$dir = Split-Path -Parent $PSScriptRoot
$outFile = Join-Path $dir 'digital_clock.bdf'

$script:ax = 0
$script:ay = 0
$script:labels = New-Object System.Collections.ArrayList
$script:symBoxes = New-Object System.Collections.ArrayList
$script:pinBoxes = New-Object System.Collections.ArrayList

function Read-Symbol([string]$entity) {
  $txt = [IO.File]::ReadAllText((Join-Path $dir "$entity.bsf"))
  $m = [regex]::Match($txt, '\(symbol\s*\r?\n\s*\(rect (\d+) (\d+) (\d+) (\d+)\)')
  $ports = @{}
  foreach ($pm in [regex]::Matches($txt, '(?s)\(port\s+\(pt (\d+) (\d+)\)\s+\((input|output)\)\s+\(text "([^"]+)"')) {
    $nm = $pm.Groups[4].Value
    if ($nm.Contains('[')) { $nm = $nm.Substring(0, $nm.IndexOf('[')) }
    $ports[$nm] = @{ dir = $pm.Groups[3].Value; x = [int]$pm.Groups[1].Value; y = [int]$pm.Groups[2].Value }
  }
  return @{ W = [int]$m.Groups[3].Value; H = [int]$m.Groups[4].Value; ports = $ports }
}

$script:syms = @{}

function Get-Sym([string]$entity) {
  if (-not $script:syms.ContainsKey($entity)) { $script:syms[$entity] = Read-Symbol $entity }
  return $script:syms[$entity]
}

function Translate-Bsf([string]$entity, [int]$X, [int]$Y, [string]$inst) {
  $txt = [IO.File]::ReadAllText((Join-Path $dir "$entity.bsf"))
  $i = $txt.IndexOf('(symbol')
  $blk = $txt.Substring($i)
  $script:ax = $X - 16
  $script:ay = $Y - 16
  $blk = [regex]::Replace($blk, '(?m)^(\(symbol\s*\r?\n\s*\(rect )(-?\d+) (-?\d+) (-?\d+) (-?\d+)\)', {
    param($m)
    $w = [int]$m.Groups[4].Value - [int]$m.Groups[2].Value
    $h = [int]$m.Groups[5].Value - [int]$m.Groups[3].Value
    '{0}{1} {2} {3} {4})' -f $m.Groups[1].Value, $script:ax, $script:ay, ($script:ax + $w), ($script:ay + $h)
  })
  $blk = $blk.Replace('(text "inst" ', ('(text "' + $inst + '" '))
  $blk = [regex]::Replace($blk, '(?m)^\s*\(annotation_block[^\r\n]*\r?\n', '')
  return $blk.TrimEnd()
}

function Get-InputPin([string]$name, [int]$x, [int]$y) {
  $w = [Math]::Max(24, 8 * $name.Length)
  $s = @"
(pin
	(input)
	(rect $x $y $($x+176) $($y+16))
	(text "INPUT" (rect 133 0 161 10)(font "Arial" (font_size 6)))
	(text "$name" (rect 9 0 $(9+$w) 12)(font "Arial" ))
	(pt 176 8)
	(drawing
		(line (pt 92 12)(pt 117 12))
		(line (pt 92 4)(pt 117 4))
		(line (pt 121 8)(pt 176 8))
		(line (pt 92 12)(pt 92 4))
		(line (pt 117 4)(pt 121 8))
		(line (pt 117 12)(pt 121 8))
	)
	(text "VCC" (rect 136 7 156 17)(font "Arial" (font_size 6)))
	(annotation_block (location)(rect 0 $($y+16) 56 $($y+32)))
)
"@
  return $s.TrimEnd()
}

function Get-OutputPin([string]$name, [int]$x, [int]$y) {
  $w = [Math]::Max(24, 8 * $name.Length)
  $s = @"
(pin
	(output)
	(rect $x $y $($x+176) $($y+16))
	(text "OUTPUT" (rect 1 0 39 10)(font "Arial" (font_size 6)))
	(text "$name" (rect 90 0 $(90+$w) 12)(font "Arial" ))
	(pt 0 8)
	(drawing
		(line (pt 0 8)(pt 52 8))
		(line (pt 52 4)(pt 78 4))
		(line (pt 52 12)(pt 78 12))
		(line (pt 52 12)(pt 52 4))
		(line (pt 78 4)(pt 82 8))
		(line (pt 82 8)(pt 78 12))
		(line (pt 78 12)(pt 82 8))
	)
	(annotation_block (location)(rect $($x+176) $($y+16) $($x+232) $($y+32)))
)
"@
  return $s.TrimEnd()
}

function New-Stub([int]$px, [int]$py, [string]$side, [string]$net) {
  # side 'in'  : stub goes LEFT  from pin tip (px,py); label right-aligned beside stub end
  # side 'out' : stub goes RIGHT from pin tip (px,py); label left-aligned beside stub end
  $stub = 30
  $w = 8 * $net.Length + 6
  $isBus = $net.Contains('[')
  if ($side -eq 'in') {
    $x1 = $px - $stub; $x2 = $px
    $tx1 = $px - $stub - 3 - $w; $tx2 = $px - $stub - 3
  } else {
    $x1 = $px; $x2 = $px + $stub
    $tx1 = $px + $stub + 3; $tx2 = $tx1 + $w
  }
  $ty1 = $py - 6; $ty2 = $py + 6
  [void]$script:labels.Add(@{ x1 = $tx1; y1 = $ty1; x2 = $tx2; y2 = $ty2; text = $net })
  $busLine = ''
  if ($isBus) { $busLine = "`n`t(bus)" }
  return "(connector`n`t(text `"$net`" (rect $tx1 $ty1 $tx2 $ty2)(font `"Arial`" ))`n`t(pt $x1 $py)`n`t(pt $x2 $py)$busLine`n)"
}

# ---------------- layout parameters ----------------
$pinX = 16
$outPinX = 2350

$symbols = @(
  @{ inst = 'u_div';  ent = 'clk_div';   x = 460;  y = 60;  conn = @{ CLK='CLK'; PAUSE='PAUSE'; EN_1HZ='EN_1HZ'; EN_100HZ='EN_100HZ'; TONE='TONE' } },
  @{ inst = 'u_key';  ent = 'key_ctrl';  x = 460;  y = 200; conn = @{ CLK='CLK'; KEY0='KEY0'; KEY1='KEY1'; KEY2='KEY2'; KEY3='KEY3'; CUR_H='H24[7..0]'; CUR_M='MIN[7..0]'; CUR_AH='AH[7..0]'; CUR_AM='AM[7..0]'; PAUSE='PAUSE'; SW_RUN='SW_RUN'; SW_RESET='SW_RESET'; LOAD_H='LOAD_H'; LOAD_M='LOAD_M'; LOAD_AH='LOAD_AH'; LOAD_AM='LOAD_AM'; DIN_H='DIN_H[7..0]'; DIN_H12='DIN_H12[7..0]'; DIN_M='DIN_M[7..0]'; DIN_AH='DIN_AH[7..0]'; DIN_AM='DIN_AM[7..0]' } },
  @{ inst = 'u_areg'; ent = 'alarm_reg'; x = 460;  y = 460; conn = @{ CLK='CLK'; LOAD_AH='LOAD_AH'; DIN_AH='DIN_AH[7..0]'; LOAD_AM='LOAD_AM'; DIN_AM='DIN_AM[7..0]'; AH='AH[7..0]'; AM='AM[7..0]' } },
  @{ inst = 'u_sw';   ent = 'stopwatch'; x = 460;  y = 630; conn = @{ CLK='CLK'; EN_100HZ='EN_100HZ'; RUN='SW_RUN'; RESET='SW_RESET'; Q='SW_Q[23..0]' } },
  @{ inst = 'u_sec';  ent = 'cnt60';     x = 990;  y = 60;  conn = @{ CLK='CLK'; EN='EN_1HZ'; Q='SEC[7..0]'; COUT='CO_SEC' } },
  @{ inst = 'u_min';  ent = 'cnt60';     x = 990;  y = 200; conn = @{ CLK='CLK'; EN='CO_SEC'; LOAD='LOAD_M'; DIN='DIN_M[7..0]'; Q='MIN[7..0]'; COUT='CO_MIN' } },
  @{ inst = 'u_h24';  ent = 'cnt24';     x = 990;  y = 340; conn = @{ CLK='CLK'; EN='CO_MIN'; LOAD='LOAD_H'; DIN='DIN_H[7..0]'; Q='H24[7..0]' } },
  @{ inst = 'u_h12';  ent = 'cnt12';     x = 990;  y = 480; conn = @{ CLK='CLK'; EN='CO_MIN'; LOAD='LOAD_H'; DIN='DIN_H12[7..0]'; Q='H12[7..0]' } },
  @{ inst = 'u_mux';  ent = 'mux_12_24'; x = 990;  y = 620; conn = @{ H24='H24[7..0]'; H12='H12[7..0]'; SEL='SW0'; Y='HOUR[7..0]' } },
  @{ inst = 'u_cmp';  ent = 'time_cmp';  x = 990;  y = 760; conn = @{ CUR_H='HOUR[7..0]'; CUR_M='MIN[7..0]'; SET_H='AH[7..0]'; SET_M='AM[7..0]'; EQ='EQ_SIG' } },
  @{ inst = 'u_sel';  ent = 'disp_sel';  x = 1460; y = 280; conn = @{ HOUR='HOUR[7..0]'; MIN='MIN[7..0]'; SEC='SEC[7..0]'; SW_Q='SW_Q[23..0]'; SEL='SW1'; D5='D5[3..0]'; D4='D4[3..0]'; D3='D3[3..0]'; D2='D2[3..0]'; D1='D1[3..0]'; D0='D0[3..0]' } },
  @{ inst = 'u_dec5'; ent = 'seg7_dec';  x = 1900; y = 150; conn = @{ BCD='D5[3..0]'; SEG='HEX5[6..0]' } },
  @{ inst = 'u_dec4'; ent = 'seg7_dec';  x = 1900; y = 240; conn = @{ BCD='D4[3..0]'; SEG='HEX4[6..0]' } },
  @{ inst = 'u_dec3'; ent = 'seg7_dec';  x = 1900; y = 330; conn = @{ BCD='D3[3..0]'; SEG='HEX3[6..0]' } },
  @{ inst = 'u_dec2'; ent = 'seg7_dec';  x = 1900; y = 420; conn = @{ BCD='D2[3..0]'; SEG='HEX2[6..0]' } },
  @{ inst = 'u_dec1'; ent = 'seg7_dec';  x = 1900; y = 510; conn = @{ BCD='D1[3..0]'; SEG='HEX1[6..0]' } },
  @{ inst = 'u_dec0'; ent = 'seg7_dec';  x = 1900; y = 600; conn = @{ BCD='D0[3..0]'; SEG='HEX0[6..0]' } },
  @{ inst = 'u_led';  ent = 'led_ctrl';  x = 1900; y = 690; conn = @{ EQ='EQ_SIG'; TONE='TONE'; LED='ALARM_LED'; BEEP='BEEP' } }
)

# top-level input pins: name, rect top-left y
$inPins = @(
  @{ n='CLK';  y=68 },
  @{ n='KEY0'; y=132 },
  @{ n='KEY1'; y=156 },
  @{ n='KEY2'; y=180 },
  @{ n='KEY3'; y=204 },
  @{ n='SW0';  y=248 },
  @{ n='SW1';  y=272 }
)

# top-level output pins: HEX5..HEX0 aligned with seg7_dec outputs, LED_ALARM / BEEP aligned with led_ctrl outputs
$outPins = New-Object System.Collections.ArrayList
foreach ($s in $symbols) {
  $sym = Get-Sym $s.ent
  if ($s.ent -eq 'seg7_dec') {
    $i = $s.inst.Substring(5)   # e.g. u_dec5 -> 5
    $wireY = ($s.y - 16) + $sym.ports['SEG'].y
    [void]$outPins.Add(@{ n = "HEX$i[6..0]"; net = "HEX$i[6..0]"; y = $wireY - 8 })
  }
  if ($s.ent -eq 'led_ctrl') {
    [void]$outPins.Add(@{ n = 'LED_ALARM'; net = 'ALARM_LED'; y = ($s.y - 16) + $sym.ports['LED'].y - 8 })
    [void]$outPins.Add(@{ n = 'BEEP';      net = 'BEEP';      y = ($s.y - 16) + $sym.ports['BEEP'].y - 8 })
  }
}

$sb = New-Object System.Text.StringBuilder
[void]$sb.AppendLine('/*')
[void]$sb.AppendLine('WARNING: Do NOT edit the input and output ports in this file in a text')
[void]$sb.AppendLine('editor if you plan to continue editing the block that represents it in')
[void]$sb.AppendLine('the Block Editor! File corruption is VERY likely to occur.')
[void]$sb.AppendLine('*/')
[void]$sb.AppendLine('(header "graphic" (version "1.4"))')

$connectors = New-Object System.Collections.ArrayList

foreach ($p in $inPins) {
  [void]$sb.AppendLine((Get-InputPin $p.n $pinX $p.y))
  [void]$script:pinBoxes.Add(@{ x1 = $pinX; y1 = $p.y; x2 = ($pinX + 176); y2 = ($p.y + 16); name = $p.n })
  [void]$connectors.Add((New-Stub ($pinX + 176) ($p.y + 8) 'out' $p.n))
}
foreach ($p in $outPins) {
  [void]$sb.AppendLine((Get-OutputPin $p.n $outPinX $p.y))
  [void]$script:pinBoxes.Add(@{ x1 = $outPinX; y1 = $p.y; x2 = ($outPinX + 176); y2 = ($p.y + 16); name = $p.n })
  [void]$connectors.Add((New-Stub $outPinX ($p.y + 8) 'in' $p.net))
}

foreach ($s in $symbols) {
  [void]$sb.AppendLine((Translate-Bsf $s.ent $s.x $s.y $s.inst))
  $sym = Get-Sym $s.ent
  $dx = $s.x - 16
  $dy = $s.y - 16
  [void]$script:symBoxes.Add(@{ x1 = $dx; y1 = $dy; x2 = ($dx + $sym.W - 16); y2 = ($dy + $sym.H - 16); name = $s.inst })
  foreach ($port in $sym.ports.Keys) {
    $net = $s.conn[$port]
    if ([string]::IsNullOrEmpty($net)) { Write-Host "WARN unmapped port $($s.inst).$port"; continue }
    $px = $dx + $sym.ports[$port].x
    $py = $dy + $sym.ports[$port].y
    if ($sym.ports[$port].dir -eq 'input') {
      [void]$connectors.Add((New-Stub $px $py 'in' $net))
    } else {
      [void]$connectors.Add((New-Stub $px $py 'out' $net))
    }
  }
}

# ---------------- collision check ----------------
function Test-Overlap($a, $b) {
  return (($a.x1 -le $b.x2) -and ($a.x2 -ge $b.x1) -and ($a.y1 -le $b.y2) -and ($a.y2 -ge $b.y1))
}
$bad = 0
for ($i = 0; $i -lt $script:labels.Count; $i++) {
  $l = $script:labels[$i]
  foreach ($b in $script:symBoxes) { if (Test-Overlap $l $b) { $bad++; Write-Host "OVERLAP label '$($l.text)' at ($($l.x1),$($l.y1)) with symbol $($b.name)" } }
  foreach ($b in $script:pinBoxes) { if (Test-Overlap $l $b) { $bad++; Write-Host "OVERLAP label '$($l.text)' at ($($l.x1),$($l.y1)) with pin $($b.name)" } }
  for ($j = $i + 1; $j -lt $script:labels.Count; $j++) {
    if (Test-Overlap $l $script:labels[$j]) { $bad++; Write-Host "OVERLAP label '$($l.text)' at ($($l.x1),$($l.y1)) with label '$($script:labels[$j].text)' at ($($script:labels[$j].x1),$($script:labels[$j].y1))" }
  }
}
Write-Host "labels=$($script:labels.Count) symbols=$($script:symBoxes.Count) overlaps=$bad"
if ($bad -gt 0) { throw "layout has $bad overlapping text items" }

foreach ($c in $connectors) { [void]$sb.AppendLine($c) }

$final = [regex]::Replace($sb.ToString(), "(?<!\r)\n", "`r`n")
[System.IO.File]::WriteAllText($outFile, $final, (New-Object System.Text.UTF8Encoding($false)))
$maxX = 0; $maxY = 0
foreach ($b in ($script:symBoxes + $script:pinBoxes + $script:labels)) { if ($b.x2 -gt $maxX) { $maxX = $b.x2 }; if ($b.y2 -gt $maxY) { $maxY = $b.y2 } }
Write-Host "Wrote $outFile ($((Get-Item $outFile).Length) bytes)  extent=${maxX}x${maxY}"
