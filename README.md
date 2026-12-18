# 长春理工数字系统课程设计

> 基于 VHDL 的多功能电子时钟 —— 长春理工大学《数字系统课程设计》

使用 VHDL 设计的多功能数字时钟：时/分/秒计数、校时校分、12/24 小时制切换、走时启停、整点闹钟指示、秒表、6 位数码管动态扫描显示。工程在 Terasic **DE1-SoC**（Cyclone V SE `5CSEMA5F31C6`）开发板上完成 Quartus 编译、引脚约束与 JTAG 下载验证。

课程任务书与报告模板见 [`docs/`](docs/)。

> **版本说明**
> - **beta2.0**（目录 [`beta2.0/`](beta2.0/README.md)）：按指导书“传统模块化 + 原理图”方法重做——10/6/60/24/12 进制可预置计数器、12/24 选择、七段译码、键盘处理、秒表与时钟切换、比较、LED 控制等独立 VHDL 模块 + 各模块 `.bsf` 符号 + **顶层原理图 `digital_clock.bdf`**；引脚严格按指导书第十二节（6 数码管静态驱动、蜂鸣器 AE18、KEY0~3、SW0/SW1），上电即走时、12 小时制初值正确。**推荐用于课程答辩/报告**。
> - 根目录（下文）：beta1，行为级紧凑实现 + `de1soc_top` VHDL 顶层适配，适合在 DE1-SoC 上快速验证（使用 SW0~SW2、SW9 复位、LEDR0~4）。

![beta2.0 顶层原理图（Quartus 界面截图）](beta2.0/docs/modules_quartus/digital_clock_top.png)

## 功能特性

- **走时**：24 小时制时、分、秒计数；50 MHz 单时钟域 + 时钟使能（`clk_div` 产生 1 Hz / 100 Hz / 1 kHz 单拍使能），无多时钟域
- **可预置 BCD 计数器**：10 / 60 / 24 / 12 进制全部由同一个 `bcd_cnt` 实体改 `generic` 实现
- **12/24 小时制切换**：开关 `SW[0]`
- **校时 / 校分**：`KEY0` 循环切换模式，`KEY1` 对应项加 1
- **走时启停**：正常模式下 `KEY1` 切换暂停 / 继续
- **秒表**：百分秒 / 秒 / 分三级计数，`KEY2` 启停、`KEY3` 清零，`SW[2]` 与时钟显示切换
- **定时（闹钟）**：当前显示时间与设定时间相等且秒为 00 时，`LED_ALARM` 点亮 1 秒并输出约 500 Hz 方波（`BEEP`）
- **按键消抖**：`debounce` 两级同步 + 20 ms 稳定计数，按下瞬间产生单拍脉冲
- **数码管显示**：`scan6` + `seg7` 实现 1 kHz 6 位动态扫描（共阳极、段码/位选低有效）
- **DE1-SoC 适配顶层**：`de1soc_top` 把动态扫描展开为 6 组独立共阳极段码 `HEX0~HEX5`，并完成 LED/开关/按键映射

## 目录结构

```
.
├── digital_clock.qpf            beta1：Quartus 工程文件（工程名 digital_clock）
├── digital_clock.qsf            beta1：器件 / 顶层 / 源文件 / 全部引脚约束（DE1-SoC）
├── de1soc_top.sdc               50 MHz 时钟约束（SDC）
├── *.vhd                        beta1：VHDL 源码（13 个，见下表）
├── output_files/
│   └── digital_clock.sof        beta1：已编译好的烧录文件（5CSEMA5F31C6）
├── beta2.0/                     beta2.0：传统模块化 + 顶层原理图（BDF）版本，见 beta2.0/README.md
│   ├── digital_clock.bdf        顶层原理图（18 个模块符号）
│   ├── *.vhd / *.bsf            15 个模块源码及对应符号
│   ├── digital_clock.qpf/.qsf/.sdc、output_files/digital_clock.sof
│   ├── docs/modules_quartus/    Quartus 界面真实截图 16 张（顶层原理图 + 15 个模块符号）
│   └── tools/gen_bdf.ps1        由 .bsf 符号生成顶层 BDF 的布局脚本
└── docs/
    ├── 数字系统课程设计指导书.pdf
    ├── fpga实验指导书.pdf
    └── 数字系统课程设计.pdf
```

### 模块说明

| 文件 | 实体 / 包 | 功能 |
|---|---|---|
| `clock_pkg.vhd` | `clock_pkg` | 函数 `bcd_inc`（BCD 加 1、上限回绕、指定回绕初值）、`hour24_to12`（0→12，13→1 … 23→11） |
| `bcd_cnt.vhd` | `bcd_cnt` | 通用可预置 BCD 计数器；`generic` 设置上限/初值；`load` 优先于 `en`；`cout` 为组合进位 |
| `clk_div.vhd` | `clk_div` | 50 MHz 分频出 1 Hz / 100 Hz / 1 kHz 单周期使能，另给 1 Hz 方波 |
| `debounce.vhd` | `debounce` | 两级同步 + 20 ms 消抖，输出按下单拍脉冲 `key_pulse` |
| `key_ctrl.vhd` | `key_ctrl` | 5 态状态机（正常 / 校时 / 校分 / 定闹时 / 定闹分），KEY1 正常态切换暂停，KEY2/3 控秒表 |
| `mux2.vhd` | `mux2` | N 位 2 选 1 多路选择器（`sel=0` 选 a，`sel=1` 选 b） |
| `compare.vhd` | `compare` | N 位相等比较器，`eq = (a = b)` |
| `stopwatch.vhd` | `stopwatch` | 百分秒 / 秒 / 分三级 BCD 级联，输出 `MM SS CC` |
| `beep_ctrl.vhd` | `beep_ctrl` | 触发时输出约 500 Hz 方波并拉高 `led` |
| `seg7.vhd` | `seg7` | BCD→七段译码，`seg(6..0)={g,f,e,d,c,b,a}`，低电平点亮 |
| `scan6.vhd` | `scan6` | 6 位动态扫描，位选 `dig_n` 低有效，`idx=0` 为秒个位 |
| `digital_clock.vhd` | `digital_clock` | 核心顶层：计数链、校时、12/24h、闹钟、秒表、扫描、消抖 |
| `de1soc_top.vhd` | `de1soc_top` | DE1-SoC 顶层适配：实例化 `digital_clock` 并展开六组静态段码 + LED 映射 |

### 顶层数据流

```
CLOCK_50 ──> clk_div ──> en_1hz / en_100hz / en_1khz
KEY[3:0] ──> debounce ×4 ──> key_ctrl ──> load_h/m/ah/am、clk_pause、sw_run/sw_reset、state[2:0]
bcd_cnt 链：sec(60) -> min(60) -> h24(24) / h12(12)        ah(24，仅 load) / am(60，仅 load)
mux2(SW[0])：h24 / h12 -> hour_sel          mux2(SW[2])：时钟 / 秒表 -> disp
compare：hour_sel & min == ah & am -> alarm_eq
alarm_trig = SW[1] & alarm_eq & (sec == "00000000")
stopwatch：100 Hz -> 百分秒(100) -> 秒(60) -> 分(60)
scan6 + seg7：1 kHz 轮流点亮 6 位 -> HEX_SEG[6:0] / HEX_DIG[5:0]
beep_ctrl：alarm_trig -> 约 500 Hz 方波 beep + led
de1soc_top：展开为 HEX0..HEX5 静态段码；RST_N=SW[9]；LEDR0=alarm、LEDR[1..3]=state、LEDR4=beep
```

### 核心顶层 `digital_clock` 端口

| 端口 | 方向 | 说明 |
|---|---|---|
| `CLK_50M` | in | 50 MHz 时钟 |
| `RST_N` | in | 低有效复位 |
| `KEY_N[3:0]` | in | 低有效按键：0=模式，1=加/启停，2=秒表启停，3=秒表清零 |
| `SW[3:0]` | in | 0=12/24h，1=闹钟使能，2=时钟/秒表，3=备用 |
| `HEX_SEG[6:0]` | out | 低有效段码 `{g..a}` |
| `HEX_DIG[5:0]` | out | 低有效位选（第 0 位 = 秒个位） |
| `LED_ALARM` | out | 闹钟指示 |
| `LED_MODE[2:0]` | out | 模式码 |
| `BEEP` | out | 蜂鸣方波 |
| `DBG_SEC/MIN/HOUR[7:0]`、`DBG_ALARM` | out | 调试输出（上板可悬空） |

## DE1-SoC 引脚分配（`de1soc_top`，全部 3.3-V LVTTL）

| 顶层信号 | 板载 | 引脚 |
|---|---|---|
| `CLOCK_50` | CLOCK_50 (50 MHz) | AF14 |
| `KEY[3:0]` | KEY3..KEY0 | Y16 / W15 / AA15 / AA14 |
| `SW[3:0]` | SW3..SW0 | AF10 / AF9 / AC12 / AB12 |
| `SW[8..4]`、`SW[9]` | SW4..SW8 未用、SW9=复位 | AD11、AD12、AE11、AC9、AD10；SW9=AE12 |
| `LEDR[0..4]` | LEDR0=alarm，LEDR1..3=state(0..2)，LEDR4=beep | V16、W16、V17、V18、W17 |
| `HEX0[6:0]` | 秒个位 | AE26 AE27 AE28 AG27 AF28 AG28 AH28 |
| `HEX1[6:0]` | 秒十位 | AJ29 AH29 AH30 AG30 AF29 AF30 AD27 |
| `HEX2[6:0]` | 分个位 | AB23 AE29 AD29 AC28 AD30 AC29 AC30 |
| `HEX3[6:0]` | 分十位 | AD26 AC27 AD25 AC25 AB28 AB25 AB22 |
| `HEX4[6:0]` | 时个位 | AA24 Y23 Y24 W22 W24 V23 W25 |
| `HEX5[6:0]` | 时十位 | V25 AA28 Y27 AB27 AB26 AA26 AA25 |

> `HEXx[0..6]` 对应段 a..g，共阳极低有效。

## 编译与烧录

### 环境

- 已验证：**Quartus Prime 23.1std.1 Lite Edition**（仓库内 `.sof` 由该版本生成）
- 同样支持 **Quartus Prime 17.1** 等支持 Cyclone V 的版本（Lite / Standard 均可），需安装 Cyclone V 器件支持

### 步骤

1. 打开 `digital_clock.qpf`，确认 `Device = 5CSEMA5F31C6`、`Top-Level Entity = de1soc_top`。
2. 编译：
   - GUI：`Processing → Start Compilation`
   - 命令行：`quartus_sh --flow compile digital_clock -c digital_clock`
   - 成功输出：`output_files/digital_clock.sof`（0 errors；约 249 ALM / 345 寄存器 / 62 引脚，时序收敛）
3. 安装 USB-Blaster II 驱动：若设备管理器出现未知设备 `USB\VID_09FB&PID_6810`（Code 28），更新驱动指向 `<Quartus 安装目录>\quartus\drivers\usb-blaster-ii`。装好后 `jtagconfig` 应显示：
   ```
   1) DE-SoC [USB-1]
      4BA00477   SOCVHPS
      02D120DD   5CSE(BA5|MA5)/..
   ```
4. 烧录（JTAG，掉电丢失）：
   - GUI：`Tools → Programmer` → Hardware Setup 选 `DE-SoC [USB-1]` → Mode `JTAG` → `Auto Detect` → 选中 **5CSEMA5F31** → Change File 选 `output_files/digital_clock.sof` → 勾 `Program/Configure` → `Start`
   - 命令行：
     ```
     quartus_pgm -c "DE-SoC [USB-1]" -m jtag -o "p;output_files/digital_clock.sof@2"
     ```
     （`@2` 表示 JTAG 链第 2 个器件即 FPGA，第 1 个是 HPS）
   - 日志出现 `Configuration succeeded` 即成功

### 其他板卡

若使用带位选线的实验箱等：把 qsf 中 `DEVICE` / `TOP_LEVEL_ENTITY` 改为目标板（顶层用 `digital_clock`），并按该板引脚表替换 `set_location_assignment` / `set_instance_assignment` 段即可，核心 12 个 VHDL 文件无需修改。

## 上板操作

| 器件 | 作用 |
|---|---|
| **SW9** | 复位：拨下=复位（时间清 00:00:00），**拨上=运行** |
| SW0 | 12/24 小时制：0=24h，1=12h |
| SW1 | 闹钟使能：1=开 |
| SW2 | 显示选择：0=时钟（HH:MM:SS），1=秒表（MM:SS:CC） |
| SW3~SW8 | 未使用 |
| KEY0 | 模式切换：正常 → 校时 → 校分 → 定闹时 → 定闹分 → 正常 |
| KEY1 | 设置模式：当前项 +1（不连发）；正常模式：走时暂停 / 继续 |
| KEY2 | 秒表 启 / 停 |
| KEY3 | 秒表清零（并停） |
| LEDR0 | 闹钟触发指示（触发时亮 1 秒） |
| LEDR3..1 | 模式码：000 正常、001 校时、010 校分、011 定闹时、100 定闹分 |
| LEDR4 | `BEEP` 输出（闹钟时约 500 Hz 方波） |
| LEDR5..9 | 未驱动 |

- 显示：`HEX5 HEX4` = 时，`HEX3 HEX2` = 分，`HEX1 HEX0` = 秒；秒表模式显示 分 秒 百分秒
- 闹钟条件：`SW1=1` 且显示的小时:分钟 == 闹钟设定 且 秒==00，响 1 秒后自动停止

### 已知现象

- 设定闹钟时数码管仍显示当前走时（不显示正在设置的闹钟值），靠 LEDR3..1 判断当前在改哪一项
- 12 小时制复位后小时显示偏 1（`h12` 计数器复位初值为 01 而非 12），进入一次校时按一下 KEY1 即可按 24h→12h 正确重装
- `SW[3]` 未参与任何逻辑
- JTAG 下载的 `.sof` 掉电丢失；如需掉电保存可转为 `.jic` 写入板载 EPCQ

## 参考资料

- `docs/数字系统课程设计指导书.pdf` —— 课程设计任务书
- `docs/数字系统课程设计.pdf` —— 实习报告模板
- Terasic DE1-SoC User Manual（引脚定义）
