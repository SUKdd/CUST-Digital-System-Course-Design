# 生成 beta2.0 顶层原理图 digital_clock.bdf（Quartus Block Diagram File, graphic 1.4）
# 符号版图取自已由 quartus_map --generate_symbol 生成并验证的 *.bsf；连接采用带网络名的导线（Quartus 按名连接）
$ErrorActionPreference = 'Stop'
$dir = Split-Path -Parent $PSScriptRoot
$outFile = Join-Path $dir 'digital_clock.bdf'

$script:dx = 0
$script:dy = 0

function Translate-Bsf([string]$entity, [int]$X, [int]$Y, [string]$inst) {
  $txt = Get-Content (Join-Path $dir "$entity.bsf") -Raw
  $i = $txt.IndexOf('(symbol')
  $blk = $txt.Substring($i)
  # BDF 中嵌入的符号块：只有最外层 (rect ...) 为页面绝对坐标，其余图形/端口/文字坐标
  # 均相对符号原点（即外层 rect 左上角）。.bsf 里外层 rect 从 (16,16) 开始，
  # 所以把外层 rect 放到 (X-16, Y-16) 处，内部坐标保持原样即可。
  $script:ax = $X - 16
  $script:ay = $Y - 16
  $blk = [regex]::Replace($blk, '(?m)^(\(symbol\s*\r?\n\s*\(rect )(-?\d+) (-?\d+) (-?\d+) (-?\d+)\)', {
    param($m)
    $w = [int]$m.Groups[4].Value - [int]$m.Groups[2].Value
    $h = [int]$m.Groups[5].Value - [int]$m.Groups[3].Value
    '{0}{1} {2} {3} {4})' -f $m.Groups[1].Value, $script:ax, $script:ay, ($script:ax + $w), ($script:ay + $h)
  })
  # 实例名（第二行 "inst"）
  $blk = $blk.Replace('(text "inst" ', ('(text "' + $inst + '" '))
  # 去掉末尾参数注解块（若有）
  $blk = [regex]::Replace($blk, '(?m)^\s*\(annotation_block[^\r\n]*\r?\n', '')
  return $blk.TrimEnd()
}

function Get-PortMap([string]$entity) {
  $txt = Get-Content (Join-Path $dir "$entity.bsf") -Raw
  $map = @{}
  foreach ($m in [regex]::Matches($txt, '(?s)\(port\s+\(pt (\d+) (\d+)\)\s+\((input|output)\)\s+\(text "([^"]+)"')) {
    $map[$m.Groups[4].Value] = @{ dir = $m.Groups[3].Value; x = [int]$m.Groups[1].Value; y = [int]$m.Groups[2].Value }
  }
  return $map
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

function Get-Stub([int]$x1, [int]$y1, [int]$x2, [int]$y2, [string]$net) {
  $isBus = $net -match '\['
  $minx = [Math]::Min($x1, $x2)
  $tx = $minx + 2
  $ty = [Math]::Min($y1, $y2) - 15
  $tw = 8 * $net.Length + 4
  $busLine = if ($isBus) { "`n`t(bus)" } else { '' }
  return "(connector`n`t(text `"$net`" (rect $tx $ty $($tx+$tw) $($ty+12))(font `"Arial`" ))`n`t(pt $x1 $y1)`n`t(pt $x2 $y2)$busLine`n)"
}

# ---------------- 布局参数（锚点 = 符号外框左上角） ----------------
$symbols = @(
  @{ inst = 'u_div';  ent = 'clk_div';   x = 250; y = 48;  conn = @{ CLK='CLK'; PAUSE='PAUSE'; EN_1HZ='EN_1HZ'; EN_100HZ='EN_100HZ'; TONE='TONE' } },
  @{ inst = 'u_key';  ent = 'key_ctrl';  x = 250; y = 170; conn = @{ CLK='CLK'; KEY0='KEY0'; KEY1='KEY1'; KEY2='KEY2'; KEY3='KEY3'; CUR_H='H24[7..0]'; CUR_M='MIN[7..0]'; CUR_AH='AH[7..0]'; CUR_AM='AM[7..0]'; PAUSE='PAUSE'; SW_RUN='SW_RUN'; SW_RESET='SW_RESET'; LOAD_H='LOAD_H'; LOAD_M='LOAD_M'; LOAD_AH='LOAD_AH'; LOAD_AM='LOAD_AM'; DIN_H='DIN_H[7..0]'; DIN_H12='DIN_H12[7..0]'; DIN_M='DIN_M[7..0]'; DIN_AH='DIN_AH[7..0]'; DIN_AM='DIN_AM[7..0]' } },
  @{ inst = 'u_areg'; ent = 'alarm_reg'; x = 250; y = 420; conn = @{ CLK='CLK'; LOAD_AH='LOAD_AH'; DIN_AH='DIN_AH[7..0]'; LOAD_AM='LOAD_AM'; DIN_AM='DIN_AM[7..0]'; AH='AH[7..0]'; AM='AM[7..0]' } },
  @{ inst = 'u_sw';   ent = 'stopwatch'; x = 250; y = 570; conn = @{ CLK='CLK'; EN_100HZ='EN_100HZ'; RUN='SW_RUN'; RESET='SW_RESET'; Q='SW_Q[23..0]' } },
  @{ inst = 'u_sec';  ent = 'cnt60';     x = 560; y = 48;  conn = @{ CLK='CLK'; EN='EN_1HZ'; Q='SEC[7..0]'; COUT='CO_SEC' } },
  @{ inst = 'u_min';  ent = 'cnt60';     x = 560; y = 160; conn = @{ CLK='CLK'; EN='CO_SEC'; LOAD='LOAD_M'; DIN='DIN_M[7..0]'; Q='MIN[7..0]'; COUT='CO_MIN' } },
  @{ inst = 'u_h24';  ent = 'cnt24';     x = 560; y = 272; conn = @{ CLK='CLK'; EN='CO_MIN'; LOAD='LOAD_H'; DIN='DIN_H[7..0]'; Q='H24[7..0]' } },
  @{ inst = 'u_h12';  ent = 'cnt12';     x = 560; y = 384; conn = @{ CLK='CLK'; EN='CO_MIN'; LOAD='LOAD_H'; DIN='DIN_H12[7..0]'; Q='H12[7..0]' } },
  @{ inst = 'u_mux';  ent = 'mux_12_24'; x = 560; y = 500; conn = @{ H24='H24[7..0]'; H12='H12[7..0]'; SEL='SW0'; Y='HOUR[7..0]' } },
  @{ inst = 'u_cmp';  ent = 'time_cmp';  x = 560; y = 620; conn = @{ CUR_H='HOUR[7..0]'; CUR_M='MIN[7..0]'; SET_H='AH[7..0]'; SET_M='AM[7..0]'; EQ='EQ_SIG' } },
  @{ inst = 'u_sel';  ent = 'disp_sel';  x = 820; y = 200; conn = @{ HOUR='HOUR[7..0]'; MIN='MIN[7..0]'; SEC='SEC[7..0]'; SW_Q='SW_Q[23..0]'; SEL='SW1'; D5='D5[3..0]'; D4='D4[3..0]'; D3='D3[3..0]'; D2='D2[3..0]'; D1='D1[3..0]'; D0='D0[3..0]' } },
  @{ inst = 'u_dec5'; ent = 'seg7_dec';  x = 1080; y = 180; conn = @{ BCD='D5[3..0]'; SEG='HEX5[6..0]' } },
  @{ inst = 'u_dec4'; ent = 'seg7_dec';  x = 1080; y = 260; conn = @{ BCD='D4[3..0]'; SEG='HEX4[6..0]' } },
  @{ inst = 'u_dec3'; ent = 'seg7_dec';  x = 1080; y = 340; conn = @{ BCD='D3[3..0]'; SEG='HEX3[6..0]' } },
  @{ inst = 'u_dec2'; ent = 'seg7_dec';  x = 1080; y = 420; conn = @{ BCD='D2[3..0]'; SEG='HEX2[6..0]' } },
  @{ inst = 'u_dec1'; ent = 'seg7_dec';  x = 1080; y = 500; conn = @{ BCD='D1[3..0]'; SEG='HEX1[6..0]' } },
  @{ inst = 'u_dec0'; ent = 'seg7_dec';  x = 1080; y = 580; conn = @{ BCD='D0[3..0]'; SEG='HEX0[6..0]' } },
  @{ inst = 'u_led';  ent = 'led_ctrl';  x = 1080; y = 670; conn = @{ EQ='EQ_SIG'; TONE='TONE'; LED='ALARM_LED'; BEEP='BEEP' } }
)

# 左侧输入引脚：name, net, 引脚块左上角 y
$inPins = @(
  @{ n='CLK';  y=56 },
  @{ n='KEY0'; y=96 },
  @{ n='KEY1'; y=120 },
  @{ n='KEY2'; y=144 },
  @{ n='KEY3'; y=168 },
  @{ n='SW0';  y=208 },
  @{ n='SW1';  y=232 }
)
# 右侧输出引脚：name(总线名), net, y
$outPins = @(
  @{ n='HEX5[6..0]'; net='HEX5[6..0]'; y=188 },
  @{ n='HEX4[6..0]'; net='HEX4[6..0]'; y=268 },
  @{ n='HEX3[6..0]'; net='HEX3[6..0]'; y=348 },
  @{ n='HEX2[6..0]'; net='HEX2[6..0]'; y=428 },
  @{ n='HEX1[6..0]'; net='HEX1[6..0]'; y=508 },
  @{ n='HEX0[6..0]'; net='HEX0[6..0]'; y=588 },
  @{ n='LED_ALARM';  net='ALARM_LED'; y=678 },
  @{ n='BEEP';       net='BEEP';      y=694 }
)

$sb = New-Object System.Text.StringBuilder
[void]$sb.AppendLine('/*')
[void]$sb.AppendLine('WARNING: Do NOT edit the input and output ports in this file in a text')
[void]$sb.AppendLine('editor if you plan to continue editing the block that represents it in')
[void]$sb.AppendLine('the Block Editor! File corruption is VERY likely to occur.')
[void]$sb.AppendLine('*/')
[void]$sb.AppendLine('(header "graphic" (version "1.4"))')

$connectors = New-Object System.Collections.ArrayList
$pinX = 16
$outPinX = 1340

foreach ($p in $inPins) {
  [void]$sb.AppendLine((Get-InputPin $p.n $pinX $p.y))
  $ey = $p.y + 8
  [void]$connectors.Add((Get-Stub $($pinX + 176) $ey $($pinX + 176 + 36) $ey $p.n))
}
foreach ($p in $outPins) {
  [void]$sb.AppendLine((Get-OutputPin $p.n $outPinX $p.y))
  $ey = $p.y + 8
  [void]$connectors.Add((Get-Stub $outPinX $ey ($outPinX - 36) $ey $p.net))
}

foreach ($s in $symbols) {
  [void]$sb.AppendLine((Translate-Bsf $s.ent $s.x $s.y $s.inst))
  $pm = Get-PortMap $s.ent
  $dx = $s.x - 16
  $dy = $s.y - 16
  foreach ($port in $pm.Keys) {
    # .bsf 中总线端口名带范围（如 D5[3..0]），连接表里用基名（D5）
    $key = $port
    if ($port.Contains('[')) { $key = $port.Substring(0, $port.IndexOf('[')) }
    $net = $s.conn[$key]
    if ([string]::IsNullOrEmpty($net)) { continue }
    $px = $pm[$port].x + $dx
    $py = $pm[$port].y + $dy
    if ($pm[$port].dir -eq 'input') {
      [void]$connectors.Add((Get-Stub ($px - 36) $py $px $py $net))
    } else {
      [void]$connectors.Add((Get-Stub $px $py ($px + 36) $py $net))
    }
  }
}

foreach ($c in $connectors) { [void]$sb.AppendLine($c) }

$final = [regex]::Replace($sb.ToString(), "(?<!\r)\n", "`r`n")
[System.IO.File]::WriteAllText($outFile, $final, (New-Object System.Text.UTF8Encoding($false)))
"Wrote $outFile ($((Get-Item $outFile).Length) bytes)"
