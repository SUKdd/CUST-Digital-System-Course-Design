-- key_ctrl 仿真测试平台（50MHz，周期 20ns；每个 debounce 消抖 20ms）
-- 闭环激励：把 key_ctrl 输出的 LOAD_x/DIN_x 接回 CUR_x 输入端（模拟顶层计数器装载后的新值）
-- 验证：KEY0 模式切换 正常->校时->校分->定闹时->定闹分->正常；各设置态 KEY1 加 1 并发出 LOAD 脉冲；
--       正常态 KEY1 切换 PAUSE；KEY2 切换 SW_RUN；KEY3 发出 SW_RESET 并停秒表
library ieee;
use ieee.std_logic_1164.all;
use std.textio.all;
use work.vcd_pkg.all;

entity tb_key_ctrl is
end entity tb_key_ctrl;

architecture sim of tb_key_ctrl is
  signal clk : std_logic := '0';
  signal key0, key1, key2, key3 : std_logic := '1';   -- 低有效，初始松开

  -- 当前时间（被设置对象的寄存器）：初值 22:59，定时 22:58；仅由下方闭环进程驱动
  signal cur_h  : std_logic_vector(7 downto 0) := x"22";
  signal cur_m  : std_logic_vector(7 downto 0) := x"59";
  signal cur_ah : std_logic_vector(7 downto 0) := x"22";
  signal cur_am : std_logic_vector(7 downto 0) := x"58";

  signal pause, sw_run, sw_reset : std_logic;
  signal load_h, load_m, load_ah, load_am : std_logic;
  signal din_h, din_h12, din_m, din_ah, din_am : std_logic_vector(7 downto 0);

  -- 按键动作：按下保持 hold，松开后等待 rel（让消抖模块回到"松开"稳定态）
  procedure press(signal k : out std_logic; constant hold : in time := 22 ms; constant rel : in time := 22 ms) is
  begin
    k <= '0';
    wait for hold;
    k <= '1';
    wait for rel;
  end procedure;
begin
  clk <= not clk after 10 ns;   -- 50 MHz

  dut : entity work.key_ctrl
    port map (
      CLK => clk, KEY0 => key0, KEY1 => key1, KEY2 => key2, KEY3 => key3,
      CUR_H => cur_h, CUR_M => cur_m, CUR_AH => cur_ah, CUR_AM => cur_am,
      PAUSE => pause, SW_RUN => sw_run, SW_RESET => sw_reset,
      LOAD_H => load_h, LOAD_M => load_m, LOAD_AH => load_ah, LOAD_AM => load_am,
      DIN_H => din_h, DIN_H12 => din_h12, DIN_M => din_m, DIN_AH => din_ah, DIN_AM => din_am);

  -- 闭环：装载脉冲出现时，把 DIN 更新为当前值（模拟被设置对象的寄存器）
  process(clk)
  begin
    if rising_edge(clk) then
      if load_h  = '1' then cur_h  <= din_h;  end if;
      if load_m  = '1' then cur_m  <= din_m;  end if;
      if load_ah = '1' then cur_ah <= din_ah; end if;
      if load_am = '1' then cur_am <= din_am; end if;
    end if;
  end process;

  process
  begin
    -- 初始当前时间 22:59，定时 22:58
    wait for 100 us;

    press(key0);               -- ① KEY0：正常 -> 校时
    press(key1);               -- ② KEY1：校时 22 -> 23（DIN_H=23，DIN_H12=11）
    press(key1);               -- ③ KEY1：校时 23 -> 00（DIN_H=00，DIN_H12=12）
    press(key0);               -- ④ KEY0：校时 -> 校分
    press(key1);               -- ⑤ KEY1：校分 59 -> 00
    press(key0);               -- ⑥ KEY0：校分 -> 定闹时
    press(key1);               -- ⑦ KEY1：定闹时 22 -> 23
    press(key0);               -- ⑧ KEY0：定闹时 -> 定闹分
    press(key1);               -- ⑨ KEY1：定闹分 58 -> 59
    press(key0);               -- ⑩ KEY0：定闹分 -> 正常
    press(key1);               -- ⑪ KEY1（正常态）：PAUSE 0 -> 1
    press(key1);               -- ⑫ KEY1（正常态）：PAUSE 1 -> 0
    press(key2);               -- ⑬ KEY2：SW_RUN 0 -> 1
    press(key3);               -- ⑭ KEY3：SW_RESET 脉冲，SW_RUN -> 0
    wait for 1 ms;
    wait;
  end process;

  -- 轻量 VCD 记录：只记录按键/控制输出/数据总线；CLK 仅在 6 个装载脉冲窗口内记录
  -- 第 i 个按键动作起点 a_i = 100us + (i-1)*44ms；对应脉冲约在 a_i + 20.00007ms
  log : process(clk, key0, key1, key2, key3, pause, sw_run, sw_reset,
                load_h, load_m, load_ah, load_am, din_h, din_h12, din_m, din_ah, din_am)
    file f : text open write_mode is "sim/wave/tb_key_ctrl.vcd";
    variable started : boolean := false;
    variable win  : boolean;
    variable slow : boolean;
    variable t    : integer;
  begin
    if not started then
      started := true;
      wline(f, "$timescale 1ns $end");
      wline(f, "$scope module tb_key_ctrl $end");
      wline(f, "$var reg 1 ! KEY0 $end");
      wline(f, "$var reg 1 "" KEY1 $end");
      wline(f, "$var reg 1 # KEY2 $end");
      wline(f, "$var reg 1 $ KEY3 $end");
      wline(f, "$var reg 1 % PAUSE $end");
      wline(f, "$var reg 1 & SW_RUN $end");
      wline(f, "$var reg 1 ' SW_RESET $end");
      wline(f, "$var reg 1 ( LOAD_H $end");
      wline(f, "$var reg 1 ) LOAD_M $end");
      wline(f, "$var reg 1 * LOAD_AH $end");
      wline(f, "$var reg 1 + LOAD_AM $end");
      wline(f, "$var reg 8 , DIN_H[7:0] $end");
      wline(f, "$var reg 8 - DIN_H12[7:0] $end");
      wline(f, "$var reg 8 . DIN_M[7:0] $end");
      wline(f, "$var reg 8 / DIN_AH[7:0] $end");
      wline(f, "$var reg 8 : DIN_AM[7:0] $end");
      wline(f, "$var reg 1 ; CLK $end");
      wline(f, "$upscope $end");
      wline(f, "$enddefinitions $end");
      wline(f, "#0");
      wline(f, "1!"); wline(f, "1"""); wline(f, "1#"); wline(f, "1$");
      wline(f, "0%"); wline(f, "0&"); wline(f, "0'");
      wline(f, "0("); wline(f, "0)"); wline(f, "0*"); wline(f, "0+");
      wline(f, "b00000000 ,"); wline(f, "b00000000 -");
      wline(f, "b00000000 ."); wline(f, "b00000000 /"); wline(f, "b00000000 :");
      wline(f, "0;");
    else
      -- 装载脉冲窗口：[a_i+19.97ms, a_i+20.05ms]，i = 2,3,5,7,9,14
      win := (now >= 64070000 ns and now <= 64150000 ns) or
             (now >= 108070000 ns and now <= 108150000 ns) or
             (now >= 196070000 ns and now <= 196150000 ns) or
             (now >= 284070000 ns and now <= 284150000 ns) or
             (now >= 372070000 ns and now <= 372150000 ns) or
             (now >= 592070000 ns and now <= 592150000 ns);
      slow := key0'event or key1'event or key2'event or key3'event or pause'event or
              sw_run'event or sw_reset'event or load_h'event or load_m'event or
              load_ah'event or load_am'event or din_h'event or din_h12'event or
              din_m'event or din_ah'event or din_am'event;
      if slow or (clk'event and win) then
        t := now / 1 ns;
        wline(f, "#" & integer'image(t));
        if clk'event and win then wline(f, to_string(clk) & ";"); end if;
        if key0'event then wline(f, to_string(key0) & "!"); end if;
        if key1'event then wline(f, to_string(key1) & """"); end if;
        if key2'event then wline(f, to_string(key2) & "#"); end if;
        if key3'event then wline(f, to_string(key3) & "$"); end if;
        if pause'event then wline(f, to_string(pause) & "%"); end if;
        if sw_run'event then wline(f, to_string(sw_run) & "&"); end if;
        if sw_reset'event then wline(f, to_string(sw_reset) & "'"); end if;
        if load_h'event then wline(f, to_string(load_h) & "("); end if;
        if load_m'event then wline(f, to_string(load_m) & ")"); end if;
        if load_ah'event then wline(f, to_string(load_ah) & "*"); end if;
        if load_am'event then wline(f, to_string(load_am) & "+"); end if;
        if din_h'event then wline(f, "b" & to_string(din_h) & " ,"); end if;
        if din_h12'event then wline(f, "b" & to_string(din_h12) & " -"); end if;
        if din_m'event then wline(f, "b" & to_string(din_m) & " ."); end if;
        if din_ah'event then wline(f, "b" & to_string(din_ah) & " /"); end if;
        if din_am'event then wline(f, "b" & to_string(din_am) & " :"); end if;
      end if;
    end if;
  end process;
end architecture sim;
