-- 秒表：百分秒 / 秒 / 分，三级 BCD 计数器级联
-- q(23 downto 0) = MM SS CC（6 个 BCD 数字）
library ieee;
use ieee.std_logic_1164.all;

entity stopwatch is
  port (
    clk       : in  std_logic;
    rst_n     : in  std_logic;
    en_100hz  : in  std_logic;
    run       : in  std_logic;
    reset     : in  std_logic;
    q         : out std_logic_vector(23 downto 0)
  );
end entity stopwatch;

architecture rtl of stopwatch is
  signal cc, ss, mm   : std_logic_vector(7 downto 0);
  signal en_cc        : std_logic;
  signal co_cc, co_ss : std_logic;
  signal rst_all      : std_logic;
begin

  en_cc   <= en_100hz and run;
  rst_all <= rst_n and (not reset);

  u_cc : entity work.bcd_cnt
    generic map (MAX_TENS => 9, MAX_ONES => 9, INIT_TENS => 0, INIT_ONES => 0)
    port map (clk => clk, rst_n => rst_all, en => en_cc, load => '0',
              din => "00000000", q => cc, cout => co_cc);

  u_ss : entity work.bcd_cnt
    generic map (MAX_TENS => 5, MAX_ONES => 9, INIT_TENS => 0, INIT_ONES => 0)
    port map (clk => clk, rst_n => rst_all, en => co_cc, load => '0',
              din => "00000000", q => ss, cout => co_ss);

  u_mm : entity work.bcd_cnt
    generic map (MAX_TENS => 5, MAX_ONES => 9, INIT_TENS => 0, INIT_ONES => 0)
    port map (clk => clk, rst_n => rst_all, en => co_ss, load => '0',
              din => "00000000", q => mm, cout => open);

  q <= mm & ss & cc;

end architecture rtl;
