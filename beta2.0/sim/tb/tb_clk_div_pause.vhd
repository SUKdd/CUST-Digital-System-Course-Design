-- clk_div_pause 仿真测试平台（50MHz 时钟；PAUSE=1 走时暂停）
-- 验证：PAUSE=1 时 EN_1HZ 被屏蔽（1s 处无脉冲），而 EN_100HZ/TONE 不受影响仍正常输出
library ieee;
use ieee.std_logic_1164.all;
use std.textio.all;
use work.vcd_pkg.all;

entity tb_clk_div_pause is
end entity tb_clk_div_pause;

architecture sim of tb_clk_div_pause is
  signal clk      : std_logic := '0';
  signal pause    : std_logic := '1';
  signal en_1hz   : std_logic;
  signal en_100hz : std_logic;
  signal tone     : std_logic;
begin
  clk <= not clk after 10 ns;   -- 50 MHz

  dut : entity work.clk_div
    port map (CLK => clk, PAUSE => pause, EN_1HZ => en_1hz, EN_100HZ => en_100hz, TONE => tone);

  process
  begin
    pause <= '1';
    wait for 1020 ms;
    wait;
  end process;

  -- 轻量 VCD 记录：EN_1HZ / EN_100HZ / TONE 全程记录；CLK 仅在 1s 附近窗口内记录
  log : process(clk, en_1hz, en_100hz, tone)
    file f : text open write_mode is "sim/wave/tb_clk_div_pause.vcd";
    variable started : boolean := false;
    variable win  : boolean;
    variable slow : boolean;
    variable t    : integer;
  begin
    if not started then
      started := true;
      wline(f, "$timescale 1ns $end");
      wline(f, "$scope module tb_clk_div_pause $end");
      wline(f, "$var reg 1 ! EN_1HZ $end");
      wline(f, "$var reg 1 "" EN_100HZ $end");
      wline(f, "$var reg 1 # TONE $end");
      wline(f, "$var reg 1 $ CLK $end");
      wline(f, "$var reg 1 % PAUSE $end");
      wline(f, "$upscope $end");
      wline(f, "$enddefinitions $end");
      wline(f, "#0");
      wline(f, "0!"); wline(f, "0"""); wline(f, "0#"); wline(f, "0$"); wline(f, "1%");
    else
      win := (now >= 999970000 ns and now <= 1000030000 ns);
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
