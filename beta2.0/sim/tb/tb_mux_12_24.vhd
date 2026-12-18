-- mux_12_24 仿真测试平台
-- 验证：SEL=0 选 24 小时制 H24，SEL=1 选 12 小时制 H12
library ieee;
use ieee.std_logic_1164.all;

entity tb_mux_12_24 is
end entity tb_mux_12_24;

architecture sim of tb_mux_12_24 is
  signal h24, h12 : std_logic_vector(7 downto 0);
  signal sel      : std_logic;
  signal y        : std_logic_vector(7 downto 0);
begin
  dut : entity work.mux_12_24
    port map (H24 => h24, H12 => h12, SEL => sel, Y => y);

  process
  begin
    h24 <= x"23";
    h12 <= x"11";
    sel <= '0';                       -- 选 24 小时制：Y=23
    wait for 60 ns;
    sel <= '1';                       -- 选 12 小时制：Y=11
    wait for 60 ns;
    sel <= '0';                       -- Y=23
    wait for 60 ns;
    h12 <= x"07";                     -- 改变 H12，SEL=0 输出仍为 23
    wait for 40 ns;
    sel <= '1';                       -- Y=07
    wait for 60 ns;
    h24 <= x"05";                     -- 改变 H24，SEL=1 输出仍为 07
    wait for 40 ns;
    sel <= '0';                       -- Y=05
    wait for 80 ns;
    wait;
  end process;
end architecture sim;
