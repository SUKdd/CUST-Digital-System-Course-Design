-- cnt10 仿真测试平台（50MHz，周期 20ns）
-- 验证：EN 使能计数 0~9 回绕、COUT 进位（9 且 EN=1）、LOAD 同步预置（优先于 EN）
library ieee;
use ieee.std_logic_1164.all;

entity tb_cnt10 is
end entity tb_cnt10;

architecture sim of tb_cnt10 is
  signal clk  : std_logic := '0';
  signal en   : std_logic := '0';
  signal load : std_logic := '0';
  signal din  : std_logic_vector(3 downto 0) := "0000";
  signal q    : std_logic_vector(3 downto 0);
  signal cout : std_logic;
begin
  clk <= not clk after 10 ns;   -- 50 MHz

  dut : entity work.cnt10
    port map (CLK => clk, EN => en, LOAD => load, DIN => din, Q => q, COUT => cout);

  process
  begin
    -- 0~100ns：EN=0 空闲，保持 0
    wait for 100 ns;
    en <= '1';                       -- 100ns：开始计数（10 进制循环）
    wait for 320 ns;                 -- 10 个时钟后回到 0，再计到 6
    en <= '0';                       -- 420ns：EN=0 保持当前值 6
    wait for 80 ns;
    en <= '1';                       -- 500ns：继续计数
    wait for 40 ns;                  -- 540ns
    load <= '1'; din <= "0101";      -- 同步预置 5（此时 EN=1，验证 LOAD 优先）
    wait for 20 ns;                  -- 560ns（550ns 时钟沿装入 5）
    load <= '0'; din <= "0000";
    wait for 120 ns;                 -- 计数 6,7,8,9,0,1
    en <= '0';                       -- 680ns：EN=0 保持 1
    wait for 120 ns;
    wait;
  end process;
end architecture sim;
