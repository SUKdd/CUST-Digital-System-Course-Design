-- stopwatch 仿真测试平台（50MHz，周期 20ns）
-- 为缩短仿真时间，EN_100HZ 每周期给一个脉冲（相当于把 100Hz 使能加速）
-- 验证：百分秒 00~99 -> 秒进位；秒 00~59 -> 分进位；RUN 暂停/继续；RESET 同步清零
library ieee;
use ieee.std_logic_1164.all;

entity tb_stopwatch is
end entity tb_stopwatch;

architecture sim of tb_stopwatch is
  signal clk   : std_logic := '0';
  signal en100 : std_logic := '1';   -- 加速的 100Hz 使能脉冲
  signal run   : std_logic := '0';
  signal reset : std_logic := '0';
  signal q     : std_logic_vector(23 downto 0);
begin
  clk <= not clk after 10 ns;   -- 50 MHz

  dut : entity work.stopwatch
    port map (CLK => clk, EN_100HZ => en100, RUN => run, RESET => reset, Q => q);

  process
  begin
    -- 0~56ns：RUN=0，保持 00:00:00(00)
    wait for 56 ns;
    run <= '1';                 -- 56ns：开始计时
    wait for 2044 ns;           -- 2100ns：已计 100 个脉冲 -> 00:01:00
    run <= '0';                 -- 2100ns：暂停，保持当前值 00:01:02
    wait for 100 ns;            -- 2200ns
    run <= '1';                 -- 2200ns：继续计时
    wait for 122800 ns;         -- 125000ns：累计 6000 个脉冲 -> 01:00:00（分进位）
    reset <= '1';               -- 125000ns：同步清零
    wait for 300 ns;            -- 125300ns：已清零
    reset <= '0';               -- 释放清零，重新计数
    wait for 4700 ns;           -- 130000ns
    wait;
  end process;
end architecture sim;
