-- cnt24 仿真测试平台（50MHz，周期 20ns）
-- 验证：00~23 计数、23 时 COUT 进位、23 后回 00、LOAD 同步预置
library ieee;
use ieee.std_logic_1164.all;

entity tb_cnt24 is
end entity tb_cnt24;

architecture sim of tb_cnt24 is
  signal clk  : std_logic := '0';
  signal en   : std_logic := '0';
  signal load : std_logic := '0';
  signal din  : std_logic_vector(7 downto 0) := "00000000";
  signal q    : std_logic_vector(7 downto 0);
  signal cout : std_logic;
begin
  clk <= not clk after 10 ns;   -- 50 MHz

  dut : entity work.cnt24
    port map (CLK => clk, EN => en, LOAD => load, DIN => din, Q => q, COUT => cout);

  process
  begin
    -- 0~60ns：EN=0 空闲，Q=00
    wait for 60 ns;
    en <= '1';                       -- 60ns：连续计数 00~23 回绕
    wait for 540 ns;                 -- 到 600ns：23 之后回 00，再计到 03
    en <= '0';                       -- 600ns：EN=0 保持 03
    wait for 100 ns;
    load <= '1'; din <= "00100011";  -- 700ns：同步预置 23
    wait for 15 ns;                  -- 715ns（710ns 沿装入 23）
    en <= '1';                       -- EN=1 且 Q=23 -> COUT=1
    wait for 20 ns;                  -- 735ns
    load <= '0'; din <= "00000000";  -- 750ns 沿：23 -> 00 回绕
    wait for 85 ns;                  -- 计数 01 -> 02 -> 03
    en <= '0';                       -- 820ns：EN=0 保持 03
    wait for 100 ns;
    wait;
  end process;
end architecture sim;
