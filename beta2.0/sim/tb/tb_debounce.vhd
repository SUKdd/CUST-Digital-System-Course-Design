-- debounce 仿真测试平台（50MHz，周期 20ns；消抖计数 20ms = 1,000,000 个时钟）
-- 验证：① 小于 20ms 的抖动毛刺被滤除；② 稳定按下 20ms 后输出单周期高脉冲；
--       ③ 松开后再次按下可再次产生脉冲；④ 松开不产生脉冲
library ieee;
use ieee.std_logic_1164.all;
use std.textio.all;
use work.vcd_pkg.all;

entity tb_debounce is
end entity tb_debounce;

architecture sim of tb_debounce is
  signal clk   : std_logic := '0';
  signal key_n : std_logic := '1';   -- 低有效按键，初始松开
  signal key_p : std_logic;
begin
  clk <= not clk after 10 ns;   -- 50 MHz

  dut : entity work.debounce
    port map (CLK => clk, KEY_N => key_n, KEY_P => key_p);

  process
  begin
    wait for 500 us;
    -- 接触抖动：3 段毛刺，每段都 < 20ms，应被滤除（KEY_P 保持 0）
    key_n <= '0'; wait for 300 us;
    key_n <= '1'; wait for 500 us;
    key_n <= '0'; wait for 400 us;
    key_n <= '1'; wait for 300 us;    -- 此时 t = 2.0 ms
    -- 第一次稳定按下 23ms（t=2ms -> 25ms）：约 22ms 处输出单周期脉冲
    key_n <= '0'; wait for 23 ms;
    key_n <= '1'; wait for 22 ms;     -- 松开（t=47ms），松开不产生脉冲
    -- 第二次稳定按下（t=47ms -> 70ms）：约 67ms 处再输出脉冲
    key_n <= '0'; wait for 23 ms;
    key_n <= '1'; wait for 24 ms;
    wait;
  end process;

  -- 轻量 VCD 记录：KEY_N / KEY_P 全程记录；CLK 只在关注窗口内记录（避免 470 万个时钟沿写爆文件）
  log : process(clk, key_n, key_p)
    file f : text open write_mode is "sim/wave/tb_debounce.vcd";
    variable started : boolean := false;
    variable win : boolean;
    variable t   : integer;
  begin
    if not started then
      started := true;
      wline(f, "$timescale 1ns $end");
      wline(f, "$scope module tb_debounce $end");
      wline(f, "$var reg 1 ! KEY_N $end");
      wline(f, "$var reg 1 "" KEY_P $end");
      wline(f, "$var reg 1 # CLK $end");
      wline(f, "$upscope $end");
      wline(f, "$enddefinitions $end");
      wline(f, "#0");
      wline(f, "1!");
      wline(f, "0""");
      wline(f, "0#");
    else
      -- 观察窗口：抖动段(500~505us)、第一次脉冲(21.995~22.010ms)、松开(24.995~25.010ms)、第二次脉冲(66.995~67.010ms)
      win := (now >= 499000 ns and now <= 505000 ns) or
             (now >= 21995000 ns and now <= 22010000 ns) or
             (now >= 24995000 ns and now <= 25010000 ns) or
             (now >= 66995000 ns and now <= 67010000 ns);
      if key_n'event or key_p'event or (clk'event and win) then
        t := now / 1 ns;
        wline(f, "#" & integer'image(t));
        if clk'event and win then
          wline(f, to_string(clk) & "#");
        end if;
        if key_n'event then
          wline(f, to_string(key_n) & "!");
        end if;
        if key_p'event then
          wline(f, to_string(key_p) & """");
        end if;
      end if;
    end if;
  end process;
end architecture sim;
