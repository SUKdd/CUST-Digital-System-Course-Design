-- 定时时间设定（寄存）模块
-- LOAD_AH=1 时把 DIN_AH 存入定时小时寄存器；LOAD_AM=1 时把 DIN_AM 存入定时分钟寄存器
library ieee;
use ieee.std_logic_1164.all;

entity alarm_reg is
  port (
    CLK     : in  std_logic;
    LOAD_AH : in  std_logic;
    DIN_AH  : in  std_logic_vector(7 downto 0);
    LOAD_AM : in  std_logic;
    DIN_AM  : in  std_logic_vector(7 downto 0);
    AH      : out std_logic_vector(7 downto 0);
    AM      : out std_logic_vector(7 downto 0)
  );
end entity alarm_reg;

architecture rtl of alarm_reg is
  signal ah_r : std_logic_vector(7 downto 0) := (others => '0');
  signal am_r : std_logic_vector(7 downto 0) := (others => '0');
begin

  process(CLK)
  begin
    if rising_edge(CLK) then
      if LOAD_AH = '1' then
        ah_r <= DIN_AH;
      end if;
      if LOAD_AM = '1' then
        am_r <= DIN_AM;
      end if;
    end if;
  end process;

  AH <= ah_r;
  AM <= am_r;

end architecture rtl;
