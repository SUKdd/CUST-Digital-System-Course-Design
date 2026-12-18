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
