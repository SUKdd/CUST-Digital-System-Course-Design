-- 12 进制 / 24 进制小时计数器多路选择模块
-- SEL=0 选 24 小时制小时（00~23），SEL=1 选 12 小时制小时（01~12）
library ieee;
use ieee.std_logic_1164.all;

entity mux_12_24 is
  port (
    H24 : in  std_logic_vector(7 downto 0);
    H12 : in  std_logic_vector(7 downto 0);
    SEL : in  std_logic;
    Y   : out std_logic_vector(7 downto 0)
  );
end entity mux_12_24;

architecture rtl of mux_12_24 is
begin

  Y <= H24 when SEL = '0' else H12;

end architecture rtl;
