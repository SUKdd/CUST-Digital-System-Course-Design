-- clk_div 仿真测试平台（50MHz 时钟；PAUSE=0 正常走时）
-- 验证：TONE 每 1ms 翻转 -> 500Hz 方波；EN_100HZ 每 10ms 一个单周期脉冲；EN_1HZ 每 1s 一个单周期脉冲
-- 说明：1Hz 需要 5000 万个时钟（1s），仿真时间 1.02s
library ieee;
use ieee.std_logic_1164.all;
use std.textio.all;
use work.vcd_pkg.all;

entity tb_clk_div is
end entity tb_clk_div;

architecture sim of tb_clk_div is
  signal clk      : std_logic := '0';
  signal pause    : std_logic := '0';
  signal en_1hz   : std_logic;
  signal en_100hz : std_logic;
  signal tone     : std_logic;
begin
  clk <= not clk after 10 ns;   -- 50 MHz

  dut : entity work.clk_div
    port map (CLK => clk, PAUSE => pause, EN_1HZ => en_1hz, EN_100HZ => en_100hz, TONE => tone);

  process
  begin
    pause <= '0';
    wait for 1020 ms;
    wait;
  end process;

  -- 轻量 VCD 记录：EN_1HZ / EN_100HZ / TONE 全程记录；CLK 仅在两个观察窗口内记录
  log : process(clk, en_1hz, en_100hz, tone)
    file f : text open write_mode is "sim/wave/tb_clk_div.vcd";
    variable started : boolean := false;
    variable win  : boolean;
    variable slow : boolean;
    variable t    : integer;
  begin
    if not started then
      started := true;
      wline(f, "$timescale 1ns $end");
      wline(f, "$scope module tb_clk_div $end");
      wline(f, "$var reg 1 ! EN_1HZ $end");
      wline(f, "$var reg 1 "" EN_100HZ $end");
      wline(f, "$var reg 1 # TONE $end");
      wline(f, "$var reg 1 $ CLK $end");
      wline(f, "$upscope $end");
      wline(f, "$enddefinitions $end");
      wline(f, "#0");
      wline(f, "0!"); wline(f, "0"""); wline(f, "0#"); wline(f, "0$");
    else
      -- 观察窗口：10ms（EN_100HZ 脉冲 + TONE 翻转）与 1s（EN_1HZ 脉冲）
      win := (now >= 9980000 ns and now <= 10020000 ns) or
             (now >= 999970000 ns and now <= 1000030000 ns);
      slow := en_1hz'event or en_100hz'event or tone'event;
      if slow or (clk'event and win) then
        t := now / 1 ns;
        wline(f, "#" & integer'image(t));
        if clk'event and win then wline(f, to_string(clk) & "$"); end if;
        if en_1hz'event then wline(f, to_string(en_1hz) & "!"); end if;
        if en_100hz'event then wline(f, to_string(en_100hz) & """"); end if;
        if tone'event then wline(f, to_string(tone) & "#"); end if;
      end if;
    end if;
  end process;
end architecture sim;
