-- 七段数码管译码模块（LED 译码）
-- BCD(3..0) -> SEG(6..0) = {g,f,e,d,c,b,a}，共阳极低电平点亮
library ieee;
use ieee.std_logic_1164.all;

entity seg7_dec is
  port (
    BCD : in  std_logic_vector(3 downto 0);
    SEG : out std_logic_vector(6 downto 0)
  );
end entity seg7_dec;

architecture rtl of seg7_dec is
begin

  with BCD select
    SEG <= "1000000" when "0000",  -- 0
           "1111001" when "0001",  -- 1
           "0100100" when "0010",  -- 2
           "0110000" when "0011",  -- 3
           "0011001" when "0100",  -- 4
           "0010010" when "0101",  -- 5
           "0000010" when "0110",  -- 6
           "1111000" when "0111",  -- 7
           "0000000" when "1000",  -- 8
           "0010000" when "1001",  -- 9
           "1111111" when others;  -- 非法 BCD 灭灯

end architecture rtl;
