-- cnt60 仿真测试平台（50MHz，周期 20ns）
-- 验证：cnt10(个位)+cnt6(十位) 级联，00~59 计数、59 时 COUT 进位、LOAD 同步预置
library ieee;
use ieee.std_logic_1164.all;

entity tb_cnt60 is
end entity tb_cnt60;

architecture sim of tb_cnt60 is
  signal clk  : std_logic := '0';
  signal en   : std_logic := '0';
  signal load : std_logic := '0';
  signal din  : std_logic_vector(7 downto 0) := "00000000";
  signal q    : std_logic_vector(7 downto 0);
  signal cout : std_logic;
begin
  clk <= not clk after 10 ns;   -- 50 MHz

  dut : entity work.cnt60
    port map (CLK => clk, EN => en, LOAD => load, DIN => din, Q => q, COUT => cout);

  process
  begin
    -- 0~60ns：EN=0 空闲，Q=00
    wait for 60 ns;
    en <= '1';                       -- 60ns：连续计数 00~59 回绕
    wait for 1260 ns;                -- 到 1320ns：59 之后回 00，再计到 03
    en <= '0';                       -- 1320ns：EN=0 保持 03
    wait for 80 ns;
    load <= '1'; din <= "01010111";  -- 1400ns：同步预置 57（十位 5、个位 7）
    wait for 20 ns;                  -- 1420ns（1410ns 沿装入 57）
    load <= '0'; din <= "00000000";
    wait for 6 ns;
    en <= '1';                       -- 1426ns：57 -> 58 -> 59（COUT）-> 00 -> 01
    wait for 94 ns;                  -- 1520ns
    en <= '0';                       -- EN=0 保持 01
    wait for 130 ns;
    wait;
  end process;
end architecture sim;
