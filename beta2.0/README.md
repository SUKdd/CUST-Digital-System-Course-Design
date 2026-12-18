# beta2.0 —— 传统模块化设计 + 顶层原理图（BDF）

按《数字系统课程设计指导书》的**进度安排**与**标准设计流程**重做的版本：

> 各功能模块用 VHDL 描述 → 编译后 *Create Symbol* 生成可视化符号 `.bsf` → 新建 Block Diagram/Schematic File（`.bdf`）把符号连成**顶层原理图** → 分配引脚 → 编译 → 下载。

对应指导书第七节进度安排：

| 指导书条目 | 文件 | 说明 |
|---|---|---|
| (1) 10 进制可预置计数器 | `cnt10.vhd` | 0~9，`LOAD` 同步装入，`COUT` 组合进位 |
| (2) 6 进制可预置计数器 | `cnt6.vhd` | 0~5 |
| (3) 60 进制可预置计数器 | `cnt60.vhd` | `cnt10`(个位) + `cnt6`(十位) 级联 |
| (4) 24 进制可预置计数器 | `cnt24.vhd` | 00~23 |
| (5) 12 进制可预置计数器 | `cnt12.vhd` | 01~12（上电初值为 12，0 点即 12 点） |
| (6) 12/24 进制计数器多路选择 | `mux_12_24.vhd` | `SW0` 选择 H24 / H12 |
| (7) LED 译码模块 | `seg7_dec.vhd` | BCD→七段，`SEG(6..0)={g,f,e,d,c,b,a}`，共阳极低有效 |
| (8) 键盘处理模块 | `key_ctrl.vhd` | 内含 4 个 `debounce` 实例 + 5 态状态机 + 预置数据生成 |
| (9) 秒表与时钟切换模块 | `disp_sel.vhd` | `SW1` 切换，输出拆成 D5~D0 六组 4 位 BCD |
| (10) 秒表 | `stopwatch.vhd` | 两个 `cnt10`(百分秒) + 两个 `cnt60`(秒、分) 结构级联 |
| (11) LED 控制模块 | `led_ctrl.vhd` | 定时比较相等时点亮 LED、蜂鸣器输出 500 Hz |
| (12) 时钟与定时时间比较模块 | `time_cmp.vhd` | 当前时:分 与 定时时:分 比较 |
| 辅助 | `clk_div.vhd` | 50 MHz → 1 Hz / 100 Hz 使能、约 500 Hz 音源；`PAUSE` 暂停走时 |
| 辅助 | `debounce.vhd` | 两级同步 + 20 ms 消抖，按下瞬间单拍脉冲 |
| 辅助 | `alarm_reg.vhd` | 定时（闹钟）小时 / 分钟设定寄存器 |

每个模块都有同名 `.bsf` 符号文件（由 `quartus_map --generate_symbol` 生成）。

## 顶层原理图

![顶层原理图（Quartus Block Editor 界面截图）](docs/modules_quartus/digital_clock_top.png)

- 工程顶层：`digital_clock.bdf`（Quartus 中 `File → Open` 即可按原理图查看/打印/编辑）
- 上图为 Quartus Prime 23.1 Lite 的 Block Editor 中打开该 BDF 后的整窗截图：`docs/modules_quartus/digital_clock_top.png`（2584×1540）
- 18 个模块符号实例：`u_div`、`u_key`、`u_sec`、`u_min`、`u_h24`、`u_h12`、`u_mux`、`u_cmp`、`u_areg`、`u_sw`、`u_sel`、`u_dec5`~`u_dec0`、`u_led`
- 连接采用带网络名的导线（如 `EN_1HZ`、`CO_SEC`、`H24[7..0]`、`D5[3..0]`），与 Quartus 原理图编辑器中的“网络标号”等价

## 各模块原理图（Quartus 界面真实截图）

`docs/modules_quartus/` 下为 **16 张 Quartus Prime 23.1 Block Editor 界面真实截图**（PNG，2584×1540，可直接插入 Word 报告）：`digital_clock_top.png` 为顶层原理图；其余 15 张为各模块 `.bsf` 符号在 Block Editor 中放大后的整窗截图（窗口标题栏、文件标签页 `xxx.bsf`、状态栏均保留，未裁剪、未加工）。

> 层次化模块（`cnt60` = `cnt10` + `cnt6`，`stopwatch` = 2×`cnt10` + 2×`cnt60`，`key_ctrl` = 4×`debounce` + 5 态状态机）在顶层原理图中只以一个符号实例出现，Quartus 中没有单独的层次原理图页；其内部结构以对应 VHDL 源码为准，见下表“内部组成”列。

| 模块 | 功能 | 模块符号截图（Quartus 实拍） | 内部组成（见 VHDL 源码） |
|---|---|---|---|
| `clk_div` | 时钟分频：1Hz / 100Hz 使能、500Hz 音源 | [clk_div.png](docs/modules_quartus/clk_div.png) | — |
| `debounce` | 按键消抖（20 ms） | [debounce.png](docs/modules_quartus/debounce.png) | — |
| `cnt10` | 10 进制可预置计数器 | [cnt10.png](docs/modules_quartus/cnt10.png) | — |
| `cnt6` | 6 进制可预置计数器 | [cnt6.png](docs/modules_quartus/cnt6.png) | — |
| `cnt60` | 60 进制可预置计数器 | [cnt60.png](docs/modules_quartus/cnt60.png) | `cnt10`(个位) + `cnt6`(十位) 级联，个位进位作十位使能 |
| `cnt24` | 24 进制可预置计数器 | [cnt24.png](docs/modules_quartus/cnt24.png) | — |
| `cnt12` | 12 进制可预置计数器（初值 12） | [cnt12.png](docs/modules_quartus/cnt12.png) | — |
| `mux_12_24` | 12/24 小时制多路选择 | [mux_12_24.png](docs/modules_quartus/mux_12_24.png) | — |
| `key_ctrl` | 键盘处理（4×消抖 + 5 状态机） | [key_ctrl.png](docs/modules_quartus/key_ctrl.png) | 4×`debounce` + 5 态状态机（正常/校时/校分/定闹时/定闹分）+ 预置数据生成 |
| `alarm_reg` | 定时时间寄存器 | [alarm_reg.png](docs/modules_quartus/alarm_reg.png) | — |
| `time_cmp` | 时钟与定时比较器 | [time_cmp.png](docs/modules_quartus/time_cmp.png) | — |
| `stopwatch` | 秒表（百分秒/秒/分） | [stopwatch.png](docs/modules_quartus/stopwatch.png) | 2×`cnt10`(百分秒) + 2×`cnt60`(秒、分) 级联 |
| `disp_sel` | 秒表/时钟切换与 BCD 分配 | [disp_sel.png](docs/modules_quartus/disp_sel.png) | — |
| `seg7_dec` | 七段 LED 译码 | [seg7_dec.png](docs/modules_quartus/seg7_dec.png) | — |
| `led_ctrl` | LED / 蜂鸣器控制 | [led_ctrl.png](docs/modules_quartus/led_ctrl.png) | — |

截图方法：在 Quartus 中 `File → Open` 打开 `C:\fpga_clock_v2\<模块>.bsf`（或 `digital_clock.bdf`），在 Block Editor 画布上以 `Ctrl + 鼠标滚轮` 放大到符号清晰、居中，再截取整个 Quartus 窗口。

## 仿真与波形（GHDL 仿真 + GTKWave 矢量波形）

本机未安装 ModelSim / Questa（Quartus 23.1 Lite 自带的 `quartus_sim` 只是 TCL 外壳、无波形界面），因此功能仿真采用 **GHDL 6.1.0（VHDL-2008）** 运行 `sim/tb/` 下的测试平台、生成标准 VCD 波形文件（`sim/wave/*.vcd`，16 个），再用 **GTKWave 3.3.100** 以浅色主题（`tools/wave_gtk/light.gtkwaverc`，白底深绿波形）打开 VCD，通过软件自带 `File → Print To File (PostScript)` 导出矢量图，最后用 Ghostscript 10.08.1（`pdfwrite -dEPSCrop`）+ PyMuPDF 仅做页面旋转/裁白边并输出 **PDF、SVG**（矢量，可无损缩放、可直接插入报告/Word），`docs/waveforms/png/` 为同图 200 dpi 预览。

- 波形内容、信号名、数值标签、时间刻度均来自 GTKWave 的打印输出（数值为十六进制，前缀 `$`，BCD 总线按半字节显示，如 `$59` 即 59 秒）
- 生成脚本：`tools/wave_gtk/make_waveforms.py`（图清单 `FIGURES` 在脚本内；重新生成：`python tools/wave_gtk/make_waveforms.py [图名 ...]`）
- 为便于阅读，长计数过程拆成两段（`cnt60_count`/`cnt60_wrap`、`cnt24_count`/`cnt24_preload`）；`stopwatch_*` 直接显示内部 BCD 寄存器 `cc_lo/cc_hi/ss/mm`
- 测试平台修正：`tb_mux_12_24` 原先对 `h12/h24` 同时使用并发赋值与进程赋值（多驱动导致 VCD 出现 `X`），已改为进程内统一驱动；`tb_seg7_dec`、`tb_disp_sel`、`tb_time_cmp` 末尾增加 `sim_end` 标记等待，使最后一个数值/刻度不落在波形右边界上

共 26 张（每张均有 `PDF` / `SVG` 矢量版与 `PNG` 预览）：

| 波形图（链接为 PDF，矢量 SVG 见 `docs/waveforms/<同名>.svg`，PNG 预览见 `docs/waveforms/png/<同名>.png`） | 对应 VCD | 内容 |
|---|---|---|
| [clk_div](docs/waveforms/clk_div.pdf) | `tb_clk_div` | 0~20 ms 全程：`EN_100HZ` 每 10 ms 一个 20 ns 使能脉冲；`TONE` 每 1 ms 翻转（500 Hz） |
| [clk_div_1s](docs/waveforms/clk_div_1s.pdf) | `tb_clk_div` | t = 1 s 附近 2.2 µs 放大：`EN_1HZ` 单周期脉冲与 `EN_100HZ` 同沿出现，`TONE` 同步翻转 |
| [clk_div_pause](docs/waveforms/clk_div_pause.pdf) | `tb_clk_div_pause` | 同一 1 s 窗口，`PAUSE=1` 时 `EN_1HZ` 保持 0（暂停走时），`EN_100HZ`/`TONE` 不受影响 |
| [debounce](docs/waveforms/debounce.pdf) | `tb_debounce` | 0~70 ms 全程：抖动被滤除；稳定按下 20 ms 后输出单周期 `KEY_P`（22 ms、67 ms 附近），松开不产生脉冲 |
| [debounce_glitch](docs/waveforms/debounce_glitch.pdf) | `tb_debounce` | 0.4~2.2 ms 放大：`KEY_N` 3 次抖动毛刺均短于 20 ms，`KEY_P` 始终为 0 |
| [debounce_pulse](docs/waveforms/debounce_pulse.pdf) | `tb_debounce` | t ≈ 22 ms 放大：消抖计满 20 ms 后 `KEY_P` 输出 1 个时钟周期脉冲 |
| [debounce_release](docs/waveforms/debounce_release.pdf) | `tb_debounce` | t = 25 ms 放大：`KEY_N` 释放回高，`KEY_P` 保持 0 |
| [cnt10](docs/waveforms/cnt10.pdf) | `tb_cnt10` | 0~9 循环计数，`Q=9` 且 `EN=1` 时 `COUT=1`；`LOAD` 同步预置优先（装入 5） |
| [cnt6](docs/waveforms/cnt6.pdf) | `tb_cnt6` | 0~5 循环计数，`Q=5` 且 `EN=1` 时 `COUT=1`；`LOAD` 同步预置 3 |
| [cnt60_count](docs/waveforms/cnt60_count.pdf) | `tb_cnt60` | 计数段 00~20：个位 `cnt10` 逢 9 进位使能十位 `cnt6`（BCD 显示） |
| [cnt60_wrap](docs/waveforms/cnt60_wrap.pdf) | `tb_cnt60` | 59→00 回绕、`COUT` 进位，1410 ns 同步预置 57 后 57→58→59→00→01 |
| [cnt24_count](docs/waveforms/cnt24_count.pdf) | `tb_cnt24` | 计数段 00~20，`Q=23` 且 `EN=1` 时 `COUT=1` |
| [cnt24_preload](docs/waveforms/cnt24_preload.pdf) | `tb_cnt24` | 710 ns 同步预置 23，750 ns 回绕到 00 并重新计数 |
| [cnt12](docs/waveforms/cnt12.pdf) | `tb_cnt12` | 上电 12 → 01 → … → 12 循环（12 进制）；450 ns 同步预置 05 |
| [stopwatch_start](docs/waveforms/stopwatch_start.pdf) | `tb_stopwatch` | `RUN=1` 后每个 `EN_100HZ` 脉冲百分秒加 1：`cc_lo` 0→9 进位 `cc_hi`，再进位 `ss`、`mm` |
| [stopwatch_pause](docs/waveforms/stopwatch_pause.pdf) | `tb_stopwatch` | 99→00 进位；`RUN=0` 时 `cc_lo/cc_hi/ss/mm` 保持，`RUN=1` 后继续计数 |
| [stopwatch_reset](docs/waveforms/stopwatch_reset.pdf) | `tb_stopwatch` | `RESET=1` 期间同步清零为 00:00:00，125300 ns 释放后重新计数 |
| [time_cmp](docs/waveforms/time_cmp.pdf) | `tb_time_cmp` | `CUR_H/CUR_M` 与 `SET_H/SET_M` 逐项比较，仅 12:35 = 12:35 时 `EQ=1` |
| [mux_12_24](docs/waveforms/mux_12_24.pdf) | `tb_mux_12_24` | `SEL=0` 选 `H24`（23），`SEL=1` 选 `H12`（11 / 07）；未选中一路变化不影响输出 |
| [seg7_dec](docs/waveforms/seg7_dec.pdf) | `tb_seg7_dec` | BCD 0~F 依次输入，`SEG[6:0]` 输出共阳极低有效七段码（0→$40、1→$79 … A~F→$7F 灭灯） |
| [disp_sel](docs/waveforms/disp_sel.pdf) | `tb_disp_sel` | `SEL=0` 输出时钟 12:34:56 的 `D5~D0`，`SEL=1` 输出秒表 59:59:99 的 `D5~D0` |
| [alarm_reg](docs/waveforms/alarm_reg.pdf) | `tb_alarm_reg` | `LOAD_AH/LOAD_AM` 同步装入定时小时/分钟（07、30、12、45）；无 LOAD 时输入变化不影响输出 |
| [led_ctrl](docs/waveforms/led_ctrl.pdf) | `tb_led_ctrl` | `EQ=1` 时 `LED=1`、`BEEP` 输出 `TONE`（500 Hz 方波）；`EQ=0` 时 `LED=0`、`BEEP=0` |
| [key_ctrl_mode](docs/waveforms/key_ctrl_mode.pdf) | `tb_key_ctrl` | 0~594.1 ms 全程：`KEY0` 循环切模式，`KEY1` 切 `PAUSE`/发 LOAD，`KEY2` 启停秒表，`KEY3` 发 `SW_RESET` |
| [key_ctrl_load](docs/waveforms/key_ctrl_load.pdf) | `tb_key_ctrl` | 0~594.1 ms 全程：各设置态 `LOAD_*` 单周期脉冲与对应 `DIN_*`（23/11/12、59 等） |
| [key_ctrl_pulse](docs/waveforms/key_ctrl_pulse.pdf) | `tb_key_ctrl` | t = 64.1 ms 附近 103 ns 放大：`LOAD_H` 单周期脉冲，`DIN_H=23`、`DIN_H12=11` |

## 顶层端口与引脚分配（按指导书第十二节）

| 端口 | 功能 | 引脚 | 说明 |
|---|---|---|---|
| `CLK` | 全局时钟 | AF14 | 50 MHz |
| `KEY0` | 模式键 | AA14 | 低有效 |
| `KEY1` | 加 1 / 走时启停 | AA15 | 低有效 |
| `KEY2` | 秒表启停 | W15 | 低有效 |
| `KEY3` | 秒表清零 | Y16 | 低有效 |
| `SW0` | 12/24 小时制选择 | AB12 | 0=24h，1=12h |
| `SW1` | 时钟/秒表显示切换 | AC12 | 0=时钟，1=秒表 |
| `HEX0[6..0]` | 第 1 个数码管（秒个位） | AE26 AE27 AE28 AG27 AF28 AG28 AH28 | 段 a~g，共阳极低有效 |
| `HEX1[6..0]` | 第 2 个数码管（秒十位） | AJ29 AH29 AH30 AG30 AF29 AF30 AD27 | |
| `HEX2[6..0]` | 第 3 个数码管（分个位） | AB23 AE29 AD29 AC28 AD30 AC29 AC30 | |
| `HEX3[6..0]` | 第 4 个数码管（分十位） | AD26 AC27 AD25 AC25 AB28 AB25 AB22 | |
| `HEX4[6..0]` | 第 5 个数码管（时个位） | AA24 Y23 Y24 W22 W24 V23 W25 | |
| `HEX5[6..0]` | 第 6 个数码管（时十位） | V25 AA28 Y27 AB27 AB26 AA26 AA25 | |
| `BEEP` | 蜂鸣器 | AE18 | 定时匹配时输出约 500 Hz 方波 |
| `LED_ALARM` | 定时指示 LED | V16 | 板载 LEDR0（指导书未列 LED 引脚，按实验指导书表 1-1 LEDR0=V16） |

全部 `3.3-V LVTTL`。

## 上板操作（与 beta1 不同）

| 器件 | 作用 |
|---|---|
| `SW0` | 12/24 小时制：0=24h，1=12h |
| `SW1` | 显示切换：0=时钟（时 分 秒），1=秒表（分 秒 百分秒） |
| `KEY0` | 模式循环：正常 → 校时 → 校分 → 定闹时 → 定闹分 → 正常 |
| `KEY1` | 设置模式下：当前项 +1（不连发）；正常模式下：走时暂停 / 继续 |
| `KEY2` | 秒表 启 / 停 |
| `KEY3` | 秒表清零（并停秒表） |
| `LED_ALARM` | 当前显示时:分 == 定时时:分 时点亮 |
| `BEEP` | 匹配期间输出约 500 Hz 方波（实验箱底板蜂鸣器） |

- **上电即走**：本版没有外部复位引脚，所有寄存器带初值——配置完成后显示 `00 00 00`（12h 制显示 `12 00 00`）并开始计时
- **校时/校分**：`KEY0` 进入校时（/校分）后按 `KEY1` 加 1，24 进制 23→00、60 进制 59→00 回绕；数码管实时显示当前时间
- **暂停**：正常状态下按 `KEY1` 冻结走时，再按恢复
- **秒表**：`SW1` 拨上显示秒表，`KEY2` 启停、`KEY3` 清零；`SW1` 拨回时钟
- **定时（闹钟）**：`KEY0` 两次进入“定闹时”、三次进入“定闹分”，`KEY1` 设定时/分；设定完成后，当显示的小时:分钟与设定值相等时 `LED_ALARM` 亮、`BEEP` 响（该分钟内持续，分钟变化即自动停止）。**测试技巧：把定时设成当前时间，立刻就能看到灯亮/蜂鸣**

### 已知限制

- 定闹时 / 定闹分阶段数码管仍显示当前时间，没有设定值回显，只能靠按键次数记录（与 beta1 相同）
- 无模式指示灯（指导书引脚表只列了 6 数码管、蜂鸣器、4 键、2 开关；LED 仅接了定时指示）
- 12 小时制下比较时使用 12 小时制显示值，建议在 `SW0=0`（24h）下设定定时时间
- `BEEP` 引脚 AE18 只在带底板的实验箱上接有蜂鸣器；裸 DE1-SoC 上无声，但 `LED_ALARM` 仍可用
- 闹钟在“时:分相等”的整分钟内持续触发

## 编译与烧录

已验证 **Quartus Prime 23.1 Lite**；工程按 **17.1** 格式（`qpf` 版本 17.1、BDF 1.4 / BSF 1.1，17.1 及以上均可打开）。

```powershell
# 编译
quartus_sh --flow compile digital_clock -c digital_clock
# 烧录（JTAG，掉电丢失）
quartus_pgm -c "DE-SoC [USB-1]" -m jtag -o "p;output_files/digital_clock.sof@2"
```

- 编译结果：0 errors；230 ALM / 328 寄存器 / 51 引脚；时序收敛（最差 setup slack +15.3 ns，hold +0.169 ns，pulse +9.06 ns）
- 库中已含编译好的 `output_files/digital_clock.sof`
- 可能出现的无害告警：`Number of processors...`、`LogicLock... subscription`、`incomplete I/O assignments`（未用的引脚电平）
- 烧录前驱动同主 README：`<Quartus>\quartus\drivers\usb-blaster-ii`

### 重新生成原理图（可选）

```powershell
# 1) 从各模块 VHDL 生成符号（修改接口后执行）
quartus_map --generate_symbol=cnt10.vhd
# 2) 用符号重新拼出顶层 BDF（tools\gen_bdf.ps1 中可调整布局坐标）
powershell -ExecutionPolicy Bypass -File tools\gen_bdf.ps1
# 3) 截图（原 docs\modules 下由脚本绘制的示意图已删除作废，全部改用 Quartus 界面真实截图）
#    在 Quartus 中打开各 .bsf / digital_clock.bdf，Ctrl+滚轮放大居中后截整窗，存到 docs\modules_quartus\
```

## 设计报告（PDF，`docs/report/`）

按学校原版《学生实习报告》模板排版（封面、目的/要求页、进度安排及评语页、每页“长春理工大学实习报告”页眉 + 边框 + 连续页码，A4 黑白正式格式）：

| 文件 | 页数 | 说明 |
|---|---|---|
| [长春理工大学数字系统课程设计报告_完整版.pdf](docs/report/长春理工大学数字系统课程设计报告_完整版.pdf) | 53 | 完整报告：设计任务与要求、总体方案、顶层原理图、15 个模块（功能/端口/原理/Quartus 符号截图/完整 VHDL 源码）、16 个测试平台与 26 幅 GTKWave 波形分析、引脚分配、编译结果、上板操作与测试记录、**7.4 上板实物与现象图（图 7-1~7-5）**、问题与总结、参考文献 |
| [长春理工大学数字系统课程设计报告_手写版.pdf](docs/report/长春理工大学数字系统课程设计报告_手写版.pdf) | 38 | 同模板、同图号，正文/表格/VHDL 代码全部去掉，只保留章节标题、全部图片与图题、横线书写区；封面第 1/2 页与原空白模板一致，打印后手写 |

## 上板实物与现象图（`docs/photos/`）

21 张现场照片（原始分辨率，已插入报告 7.4 节）：

- `01`、`02`：时钟走时与手机时间对比（16 26 54 → 16 27 03，9 s 内秒正确进位）
- `03`~`11`：秒表待机 00 00 00、启动 00 01 10、持续 00 05 10、计数 00 07 60、运行 00 01 88 / 00 03 68、清零 00 00 00、重新启动 00 00 69、暂停保持 00 01 70
- `数码管特写/`：上述 9 个状态的六位数码管局部特写
- `现象总览.jpg`：11 个关键状态的现场照片总览
