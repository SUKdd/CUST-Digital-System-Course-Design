-- 蜂鸣器驱动 + 闹钟指示
-- en_1khz 每来一次翻转一次，得到约 500Hz 方波；trig 有效时输出方波并点亮 LED
library ieee;
use ieee.std_logic_1164.all;

entity beep_ctrl is
  port (
    clk      : in  std_logic;
    rst_n    : in  std_logic;
    en_1khz  : in  std_logic;
    trig     : in  std_logic;
    beep     : out std_logic;
    led      : out std_logic
  );
end entity beep_ctrl;

architecture rtl of beep_ctrl is
  signal sq : std_logic := '0';
begin

  process(clk, rst_n)
  begin
    if rst_n = '0' then
      sq <= '0';
    elsif rising_edge(clk) then
      if (en_1khz = '1' and trig = '1') then
        sq <= not sq;
      end if;
    end if;
  end process;

  beep <= sq when trig = '1' else '0';
  led  <= trig;

end architecture rtl;
