-- cnt12 仿真测试平台（50MHz，周期 20ns）
-- 验证：上电初值 12、12 后回 01（01~12 循环）、12 时 COUT 进位、LOAD 同步预置
library ieee;
use ieee.std_logic_1164.all;

entity tb_cnt12 is
end entity tb_cnt12;

architecture sim of tb_cnt12 is
  signal clk  : std_logic := '0';
  signal en   : std_logic := '0';
  signal load : std_logic := '0';
  signal din  : std_logic_vector(7 downto 0) := "00000000";
  signal q    : std_logic_vector(7 downto 0);
  signal cout : std_logic;
begin
  clk <= not clk after 10 ns;   -- 50 MHz

  dut : entity work.cnt12
    port map (CLK => clk, EN => en, LOAD => load, DIN => din, Q => q, COUT => cout);

  process
  begin
    -- 0~60ns：EN=0 空闲，Q=12（初值）
    wait for 60 ns;
    en <= '1';                       -- 60ns：12 -> 01 -> 02 ... 循环计数
    wait for 320 ns;                 -- 到 380ns：12 之后回 01，再计到 04
    en <= '0';                       -- 380ns：EN=0 保持 04
    wait for 56 ns;
    load <= '1'; din <= "00000101";  -- 436ns：同步预置 05
    wait for 20 ns;                  -- 456ns（450ns 沿装入 05）
    load <= '0'; din <= "00000000";
    wait for 10 ns;
    en <= '1';                       -- 466ns：05 -> 06 -> 07 -> 08
    wait for 54 ns;                  -- 520ns
    en <= '0';                       -- EN=0 保持 08
    wait for 120 ns;
    wait;
  end process;
end architecture sim;
