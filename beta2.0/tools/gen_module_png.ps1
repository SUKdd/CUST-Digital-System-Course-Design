# Generate one "module schematic sheet" PNG per VHDL module (symbol from .bsf),
# plus separate internal-structure diagrams for the hierarchical modules (cnt60 / stopwatch / key_ctrl).
# Output: docs/modules/<entity>.png  and  docs/modules/<entity>_internal.png
Add-Type -AssemblyName System.Drawing
$ErrorActionPreference = 'Stop'
$dir = Split-Path -Parent $PSScriptRoot
$outDir = Join-Path $dir 'docs\modules'
if (-not (Test-Path $outDir)) { New-Item -ItemType Directory -Path $outDir | Out-Null }

$MODS = @(
  @{ ent = 'clk_div';   title = '时钟分频模块（1Hz / 100Hz / 500Hz 使能）';                 inst = '顶层实例：u_div（×1）' },
  @{ ent = 'debounce';  title = '按键消抖模块（20 ms 稳定计数）';                          inst = '被 key_ctrl 内部例化 ×4（不直接出现在顶层）' },
  @{ ent = 'cnt10';     title = '10 进制可预置计数器（0~9）';                              inst = '被 cnt60 / stopwatch 内部例化（不直接出现在顶层）' },
  @{ ent = 'cnt6';      title = '6 进制可预置计数器（0~5）';                               inst = '被 cnt60 内部例化（不直接出现在顶层）' },
  @{ ent = 'cnt60';     title = '60 进制可预置计数器（00~59）';                            inst = '顶层实例：u_sec、u_min（×2）'; internal = 'cnt60' },
  @{ ent = 'cnt24';     title = '24 进制可预置计数器（00~23）';                            inst = '顶层实例：u_h24' },
  @{ ent = 'cnt12';     title = '12 进制可预置计数器（01~12，初值 12）';                   inst = '顶层实例：u_h12' },
  @{ ent = 'mux_12_24'; title = '12 / 24 小时制多路选择器';                                inst = '顶层实例：u_mux' },
  @{ ent = 'key_ctrl';  title = '键盘处理模块（4×消抖 + 5 状态机 + 预置数据生成）';        inst = '顶层实例：u_key'; internal = 'key_ctrl' },
  @{ ent = 'alarm_reg'; title = '定时（闹钟）时间寄存器（时、分）';                        inst = '顶层实例：u_areg' },
  @{ ent = 'time_cmp';  title = '时钟与定时时间比较器（时:分相等）';                       inst = '顶层实例：u_cmp' },
  @{ ent = 'stopwatch'; title = '秒表模块（百分秒 00~99 / 秒 / 分）';                      inst = '顶层实例：u_sw'; internal = 'stopwatch' },
  @{ ent = 'disp_sel';  title = '秒表 / 时钟显示切换与 6 位 BCD 分配';                     inst = '顶层实例：u_sel' },
  @{ ent = 'seg7_dec';  title = '七段 LED 译码器（共阳，低电平点亮）';                     inst = '顶层实例：u_dec5 ~ u_dec0（×6）' },
  @{ ent = 'led_ctrl';  title = 'LED / 蜂鸣器控制模块';                                   inst = '顶层实例：u_led' }
)

function New-Color([int]$r, [int]$g, [int]$b) { return [System.Drawing.Color]::FromArgb($r, $g, $b) }

function Read-BsfInfo([string]$ent) {
  $txt = [IO.File]::ReadAllText((Join-Path $dir "$ent.bsf"))
  $m = [regex]::Match($txt, '\(symbol\s*\r?\n\s*\(rect (\d+) (\d+) (\d+) (\d+)\)')
  $bx = [regex]::Match($txt, '\(rectangle \(rect (\d+) (\d+) (\d+) (\d+)\)')
  $ports = @()
  $rx = '(?s)\(port\s+\(pt (\d+) (\d+)\)\s+\((input|output)\)\s+\(text "[^"]+"[^\r\n]*\r?\n\s*\(text "([^"]+)"\s+\(rect (\d+) (\d+) (\d+) (\d+)\)[^\r\n]*\r?\n\s*\(line[^\r\n]*line_width (\d+)\)'
  foreach ($pm in [regex]::Matches($txt, $rx)) {
    $ports += @{ dir = $pm.Groups[3].Value; name = $pm.Groups[4].Value; ptx = [int]$pm.Groups[1].Value; pty = [int]$pm.Groups[2].Value; tx1 = [int]$pm.Groups[5].Value; ty1 = [int]$pm.Groups[6].Value; tx2 = [int]$pm.Groups[7].Value; ty2 = [int]$pm.Groups[8].Value; bus = ([int]$pm.Groups[9].Value -ge 3) }
  }
  return @{ ent = $ent; W = [int]$m.Groups[3].Value; H = [int]$m.Groups[4].Value; box = @{ x1 = [int]$bx.Groups[1].Value; y1 = [int]$bx.Groups[2].Value; x2 = [int]$bx.Groups[3].Value; y2 = [int]$bx.Groups[4].Value }; ports = $ports }
}

function Draw-Symbol([System.Drawing.Graphics]$g, $bsf, [float]$ox, [float]$oy, [float]$s) {
  $st = $g.Save()
  $g.TranslateTransform($ox, $oy)
  $g.ScaleTransform($s, $s)
  $penBox = New-Object System.Drawing.Pen((New-Color 43 58 85), 1.2)
  $fillBox = New-Object System.Drawing.SolidBrush((New-Color 255 253 240))
  $b = $bsf.box
  $g.FillRectangle($fillBox, [float]$b.x1, [float]$b.y1, [float]($b.x2 - $b.x1), [float]($b.y2 - $b.y1))
  $g.DrawRectangle($penBox, [float]$b.x1, [float]$b.y1, [float]($b.x2 - $b.x1), [float]($b.y2 - $b.y1))
  $fTitle = New-Object System.Drawing.Font('Arial', 12, [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
  $fPin = New-Object System.Drawing.Font('Arial', 12, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
  $brTitle = New-Object System.Drawing.SolidBrush((New-Color 17 17 17))
  $brPin = New-Object System.Drawing.SolidBrush((New-Color 26 42 90))
  $g.DrawString($bsf.ent, $fTitle, $brTitle, [float]5, [float](-3))
  $sfFar = New-Object System.Drawing.StringFormat
  $sfFar.Alignment = [System.Drawing.StringAlignment]::Far
  foreach ($p in $bsf.ports) {
    $edge = 0.0
    if ($p.dir -eq 'input') { $edge = [float]$b.x1 } else { $edge = [float]$b.x2 }
    $lw = 1.0
    if ($p.bus) { $lw = 3.0 }
    $pen = New-Object System.Drawing.Pen((New-Color 43 58 85), $lw)
    $g.DrawLine($pen, [float]$p.ptx, [float]$p.pty, $edge, [float]$p.pty)
    if ($p.dir -eq 'input') {
      $g.DrawString($p.name, $fPin, $brPin, [float]$p.tx1, [float]($p.ty1 - 3))
    } else {
      $pt = New-Object System.Drawing.PointF([float]$p.tx2, [float]($p.ty1 - 3))
      $g.DrawString($p.name, $fPin, $brPin, $pt, $sfFar)
    }
  }
  $g.Restore($st)
}

# ================= standalone internal-structure diagrams =================
$script:fBlkTitle = New-Object System.Drawing.Font('Microsoft YaHei', 18, [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
$script:fPinI = New-Object System.Drawing.Font('Consolas', 16, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
$script:fNetI = New-Object System.Drawing.Font('Consolas', 14, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
$script:fNoteI = New-Object System.Drawing.Font('Microsoft YaHei', 16, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
$script:sfFarI = New-Object System.Drawing.StringFormat
$script:sfFarI.Alignment = [System.Drawing.StringAlignment]::Far

function Draw-IBlock([System.Drawing.Graphics]$g, [float]$x, [float]$y, [float]$w, [string]$title, $ins, $outs) {
  $rows = [Math]::Max($ins.Count, $outs.Count)
  $pitch = 30
  $h = 46 + $rows * $pitch + 10
  $fill = New-Object System.Drawing.SolidBrush((New-Color 247 251 255))
  $penBox = New-Object System.Drawing.Pen((New-Color 43 58 85), 1.8)
  $g.FillRectangle($fill, $x, $y, $w, $h)
  $g.DrawRectangle($penBox, $x, $y, $w, $h)
  $brTitle = New-Object System.Drawing.SolidBrush((New-Color 18 51 92))
  $brPin = New-Object System.Drawing.SolidBrush((New-Color 32 32 68))
  $txtW = $g.MeasureString($title, $script:fBlkTitle).Width
  $g.DrawString($title, $script:fBlkTitle, $brTitle, [float]($x + ($w - $txtW) / 2), [float]($y + 10))
  for ($i = 0; $i -lt $ins.Count; $i++) {
    $py = $y + 56 + $i * $pitch
    $net = $ins[$i].n
    $isBus = $net.Contains('[')
    $col = if ($isBus) { New-Color 11 79 168 } else { New-Color 27 122 47 }
    $lw = if ($isBus) { 2.6 } else { 1.6 }
    if ($net -ne '-') {
      $pen = New-Object System.Drawing.Pen($col, $lw)
      $g.DrawLine($pen, [float]($x - 20), [float]$py, $x, [float]$py)
      $brLine = New-Object System.Drawing.SolidBrush($col)
      $pt = New-Object System.Drawing.PointF([float]($x - 24), [float]($py - 9))
      $g.DrawString($net, $script:fNetI, $brLine, $pt, $script:sfFarI)
    }
    $g.DrawString($ins[$i].p, $script:fPinI, $brPin, [float]($x + 10), [float]($py - 10))
  }
  for ($i = 0; $i -lt $outs.Count; $i++) {
    $py = $y + 56 + $i * $pitch
    $net = $outs[$i].n
    if ($net -ne '') {
      $isBus = $net.Contains('[')
      $col = if ($isBus) { New-Color 11 79 168 } else { New-Color 27 122 47 }
      $lw = if ($isBus) { 2.6 } else { 1.6 }
      $pen = New-Object System.Drawing.Pen($col, $lw)
      $g.DrawLine($pen, [float]($x + $w), [float]$py, [float]($x + $w + 20), [float]$py)
      $brLine = New-Object System.Drawing.SolidBrush($col)
      $g.DrawString($net, $script:fNetI, $brLine, [float]($x + $w + 24), [float]($py - 9))
    }
    $txtW = $g.MeasureString($outs[$i].p, $script:fPinI).Width
    $g.DrawString($outs[$i].p, $script:fPinI, $brPin, [float]($x + $w - 10 - $txtW), [float]($py - 10))
  }
  return $h
}

function New-Canvas([int]$W, [int]$H) {
  $bmp = New-Object System.Drawing.Bitmap $W, $H
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
  $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
  $g.Clear([System.Drawing.Color]::White)
  return @{ bmp = $bmp; g = $g }
}

function Draw-SheetHeader($g, [int]$W, [string]$line1, [string]$line2) {
  $brAccent = New-Object System.Drawing.SolidBrush((New-Color 31 95 191))
  $g.FillRectangle($brAccent, 0, 0, $W, 8)
  $fH1 = New-Object System.Drawing.Font('Microsoft YaHei', 30, [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
  $fH2 = New-Object System.Drawing.Font('Microsoft YaHei', 19, [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
  $brH1 = New-Object System.Drawing.SolidBrush((New-Color 17 34 64))
  $brH2 = New-Object System.Drawing.SolidBrush((New-Color 11 79 168))
  $g.DrawString($line1, $fH1, $brH1, 40, 18)
  $g.DrawString($line2, $fH2, $brH2, 40, 58)
  $penLine = New-Object System.Drawing.Pen((New-Color 210 216 226), 1)
  $g.DrawLine($penLine, 40, 108, ($W - 40), 108)
}

# ---- cnt60 internal ----
function Save-Internal([string]$kind) {
  $brSec = New-Object System.Drawing.SolidBrush((New-Color 11 79 168))
  $brNote = New-Object System.Drawing.SolidBrush((New-Color 70 70 70))
  $fFoot = New-Object System.Drawing.Font('Microsoft YaHei', 13, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
  $brFoot = New-Object System.Drawing.SolidBrush((New-Color 90 90 90))
  if ($kind -eq 'cnt60') {
    $W = 960
    $c = New-Canvas $W 560
    $g = $c.g
    Draw-SheetHeader $g $W 'cnt60 内部结构（层次化原理图）' '由 cnt10（个位）与 cnt6（十位）级联组成 60 进制可预置计数器'
    $y = 150
    $i1 = @(@{p='CLK';n='CLK'}, @{p='EN';n='EN'}, @{p='LOAD';n='LOAD'}, @{p='DIN[3..0]';n='DIN[3..0]'})
    $o1 = @(@{p='Q[3..0]';n='q_ones'}, @{p='COUT';n='co_ones'})
    $i2 = @(@{p='CLK';n='CLK'}, @{p='EN';n='co_ones'}, @{p='LOAD';n='LOAD'}, @{p='DIN[3..0]';n='DIN[7..4]'})
    $o2 = @(@{p='Q[3..0]';n='q_tens'}, @{p='COUT';n='COUT'})
    $h = Draw-IBlock $g 150 $y 230 'cnt10 (u_ones)' $i1 $o1
    [void](Draw-IBlock $g 640 $y 230 'cnt6 (u_tens)' $i2 $o2)
    $g.DrawString('个位计数脉冲：EN；十位计数脉冲：co_ones（个位计满 9 且 EN=1 时的进位）', $script:fNoteI, $brNote, 40, ($y + $h + 26))
    $g.DrawString('Q(7..0) = q_tens & q_ones；COUT = u_tens.COUT（EN=1 且计数=59 时输出进位）', $script:fNoteI, $brNote, 40, ($y + $h + 58))
    $g.DrawString('多功能电子时钟 beta2.0 · 模块：cnt60 · 源文件 cnt60.vhd / 子模块 cnt10.vhd、cnt6.vhd', $fFoot, $brFoot, 40, 520)
    $bmp = $c.bmp; $g.Dispose()
    $p = Join-Path $outDir 'cnt60_internal.png'; $bmp.Save($p, [System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose(); Write-Host "Wrote $p"
  }
  if ($kind -eq 'stopwatch') {
    $W = 980
    $c = New-Canvas $W 780
    $g = $c.g
    Draw-SheetHeader $g $W 'stopwatch 内部结构（层次化原理图）' '四个计数器级联：百分秒 2 位十进制 + 秒（cnt60）+ 分（cnt60）'
    $ins0 = @(@{p='CLK';n='CLK'}, @{p='EN';n='RUN&EN100'}, @{p='LOAD';n='RESET'}, @{p='DIN[3..0]';n='0000'})
    $outs0 = @(@{p='Q[3..0]';n='cc_lo'}, @{p='COUT';n='co_cc0'})
    $ins1 = @(@{p='CLK';n='CLK'}, @{p='EN';n='co_cc0'}, @{p='LOAD';n='RESET'}, @{p='DIN[3..0]';n='0000'})
    $outs1 = @(@{p='Q[3..0]';n='cc_hi'}, @{p='COUT';n='co_cc1'})
    $ins2 = @(@{p='CLK';n='CLK'}, @{p='EN';n='co_cc1'}, @{p='LOAD';n='RESET'}, @{p='DIN[7..0]';n='00000000'})
    $outs2 = @(@{p='Q[7..0]';n='ss'}, @{p='COUT';n='co_ss'})
    $ins3 = @(@{p='CLK';n='CLK'}, @{p='EN';n='co_ss'}, @{p='LOAD';n='RESET'}, @{p='DIN[7..0]';n='00000000'})
    $outs3 = @(@{p='Q[7..0]';n='mm'}, @{p='COUT';n=''})
    $h1 = 46 + 4 * 30 + 10
    $y1 = 140
    [void](Draw-IBlock $g 150 $y1 220 'cnt10 (u_cc0)' $ins0 $outs0)
    [void](Draw-IBlock $g 590 $y1 220 'cnt10 (u_cc1)' $ins1 $outs1)
    $g.DrawString('↓  co_cc1 = 百分秒计满 99 的进位', $script:fNoteI, $brNote, 590, ($y1 + $h1 + 14))
    $y2 = $y1 + $h1 + 60
    [void](Draw-IBlock $g 150 $y2 220 'cnt60 (u_sec)' $ins2 $outs2)
    [void](Draw-IBlock $g 590 $y2 220 'cnt60 (u_min)' $ins3 $outs3)
    $g.DrawString('↓  co_ss = 秒计满 59 的进位，接 u_min.EN', $script:fNoteI, $brNote, 590, ($y2 + 46 + 4 * 30 + 10 + 14))
    $g.DrawString('Q(23..0) = mm & ss & cc_hi & cc_lo；EN_100HZ 为 100Hz 使能；RESET=1 时各计数器 LOAD=1 同步清 0', $script:fNoteI, $brNote, 40, 726)
    $g.DrawString('多功能电子时钟 beta2.0 · 模块：stopwatch · 源文件 stopwatch.vhd（调用 cnt10、cnt60）', $fFoot, $brFoot, 40, 756)
    $bmp = $c.bmp; $g.Dispose()
    $p = Join-Path $outDir 'stopwatch_internal.png'; $bmp.Save($p, [System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose(); Write-Host "Wrote $p"
  }
  if ($kind -eq 'key_ctrl') {
    $W = 1120
    $c = New-Canvas $W 800
    $g = $c.g
    Draw-SheetHeader $g $W 'key_ctrl 内部结构（原理框图）' '4 个 debounce 按键消抖 + 1 个 5 状态机进程（内含 bcd_inc / hour24_to12 函数）'
    $y = 140
    $dbSpec = @(
      @{ t = 'debounce (u_db_mode)'; k = 'KEY0'; n = 'k_mode' },
      @{ t = 'debounce (u_db_inc)';  k = 'KEY1'; n = 'k_inc' },
      @{ t = 'debounce (u_db_run)';  k = 'KEY2'; n = 'k_run' },
      @{ t = 'debounce (u_db_rst)';  k = 'KEY3'; n = 'k_rst' }
    )
    for ($i = 0; $i -lt 4; $i++) {
      $ins = @(@{p='CLK';n='CLK'}, @{p='KEY_N';n=$dbSpec[$i].k})
      $outs = @(@{p='KEY_P';n=$dbSpec[$i].n})
      [void](Draw-IBlock $g 90 ($y + $i * 132) 230 $dbSpec[$i].t $ins $outs)
    }
    $sIns = @(
      @{p='CLK';n='CLK'}, @{p='k_mode';n='k_mode'}, @{p='k_inc';n='k_inc'}, @{p='k_run';n='k_run'}, @{p='k_rst';n='k_rst'},
      @{p='CUR_H[7..0]';n='CUR_H[7..0]'}, @{p='CUR_M[7..0]';n='CUR_M[7..0]'}, @{p='CUR_AH[7..0]';n='CUR_AH[7..0]'}, @{p='CUR_AM[7..0]';n='CUR_AM[7..0]'}
    )
    $sOuts = @(
      @{p='PAUSE';n='PAUSE'}, @{p='SW_RUN';n='SW_RUN'}, @{p='SW_RESET';n='SW_RESET'},
      @{p='LOAD_H';n='LOAD_H'}, @{p='LOAD_M';n='LOAD_M'}, @{p='LOAD_AH';n='LOAD_AH'}, @{p='LOAD_AM';n='LOAD_AM'},
      @{p='DIN_H[7..0]';n='DIN_H[7..0]'}, @{p='DIN_H12[7..0]';n='DIN_H12[7..0]'}, @{p='DIN_M[7..0]';n='DIN_M[7..0]'},
      @{p='DIN_AH[7..0]';n='DIN_AH[7..0]'}, @{p='DIN_AM[7..0]';n='DIN_AM[7..0]'}
    )
    $hs = Draw-IBlock $g 540 ($y + 60) 400 '状态机 + 预置数据生成（VHDL process）' $sIns $sOuts
    $ny = $y + 4 * 132 - 8
    $g.DrawString('状态转移：S_RUN → S_SET_H → S_SET_M → S_SET_AH → S_SET_AM → S_RUN（KEY0 循环切换）', $script:fNoteI, $brNote, 40, $ny)
    $g.DrawString('KEY1：设置态对应项 +1（bcd_inc 生成新值，hour24_to12 换算 12h 制，并发出 LOAD 脉冲）；正常态切换走时暂停/继续', $script:fNoteI, $brNote, 40, ($ny + 30))
    $g.DrawString('KEY2：秒表启停（SW_RUN 翻转）；KEY3：秒表清零（SW_RESET 单脉冲并停秒表）', $script:fNoteI, $brNote, 40, ($ny + 60))
    $g.DrawString('多功能电子时钟 beta2.0 · 模块：key_ctrl · 源文件 key_ctrl.vhd（调用 debounce ×4）', $fFoot, $brFoot, 40, 766)
    $bmp = $c.bmp; $g.Dispose()
    $p = Join-Path $outDir 'key_ctrl_internal.png'; $bmp.Save($p, [System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose(); Write-Host "Wrote $p"
  }
}

# ---------- 1) symbol sheets ----------
$W = 1500
foreach ($mod in $MODS) {
  $ent = $mod.ent
  $bsf = Read-BsfInfo $ent
  $symW = $bsf.W
  $symH = $bsf.H
  $s = [Math]::Min(3.0, [Math]::Min(700.0 / $symW, 620.0 / $symH))
  $symPxW = $symW * $s
  $symPxH = $symH * $s
  $ox = [float](($W - $symPxW) / 2)
  $oy = [float]140
  $H = [int]($oy + $symPxH + 80)
  if ($H -lt 520) { $H = 520 }
  $c = New-Canvas $W $H
  $g = $c.g
  Draw-SheetHeader $g $W "模块原理图：$ent" $mod.title
  $fH3 = New-Object System.Drawing.Font('Microsoft YaHei', 13, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
  $brH3 = New-Object System.Drawing.SolidBrush((New-Color 90 90 90))
  $g.DrawString("符号文件：$ent.bsf   |   源文件：$ent.vhd   |   $($mod.inst)", $fH3, $brH3, 40, 86)
  Draw-Symbol $g $bsf $ox $oy $s
  $fFoot = New-Object System.Drawing.Font('Microsoft YaHei', 12, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
  $g.DrawString('多功能电子时钟 beta2.0（DE1-SoC / 5CSEMA5F31C6）· 顶层原理图 digital_clock.bdf 的组成模块（Quartus 由 VHDL 实体生成的模块符号）', $fFoot, $brH3, 40, [float]($H - 34))
  $g.Dispose()
  $outPath = Join-Path $outDir "$ent.png"
  $c.bmp.Save($outPath, [System.Drawing.Imaging.ImageFormat]::Png)
  $c.bmp.Dispose()
  Write-Host "Wrote $outPath ($([Math]::Round((Get-Item $outPath).Length / 1KB)) KB, ${W}x${H})"
}

# ---------- 2) internal diagrams ----------
foreach ($k in 'cnt60', 'stopwatch', 'key_ctrl') { Save-Internal $k }
