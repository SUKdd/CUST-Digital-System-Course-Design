-- cnt6 仿真测试平台（50MHz，周期 20ns）
-- 验证：EN 使能计数 0~5 回绕、COUT 进位（5 且 EN=1）、LOAD 同步预置（优先于 EN）
library ieee;
use ieee.std_logic_1164.all;

entity tb_cnt6 is
end entity tb_cnt6;

architecture sim of tb_cnt6 is
  signal clk  : std_logic := '0';
  signal en   : std_logic := '0';
  signal load : std_logic := '0';
  signal din  : std_logic_vector(3 downto 0) := "0000";
  signal q    : std_logic_vector(3 downto 0);
  signal cout : std_logic;
begin
  clk <= not clk after 10 ns;   -- 50 MHz

  dut : entity work.cnt6
    port map (CLK => clk, EN => en, LOAD => load, DIN => din, Q => q, COUT => cout);

  process
  begin
    -- 0~80ns：EN=0 空闲
    wait for 80 ns;
    en <= '1';                       -- 80ns：开始计数 0~5 循环
    wait for 220 ns;                 -- 计到 5（170ns）后回 0，再计到 4
    load <= '1'; din <= "0011";      -- 300ns：同步预置 3（EN=1，验证 LOAD 优先）
    wait for 20 ns;                  -- 320ns（310ns 时钟沿装入 3）
    load <= '0'; din <= "0000";
    wait for 100 ns;                 -- 计数 4,5（COUT）,0,1,2
    en <= '0';                       -- 420ns：EN=0 保持 2
    wait for 100 ns;
    wait;
  end process;
end architecture sim;
