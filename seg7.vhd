-- BCD -> 七段译码
-- seg(6 downto 0) = {g,f,e,d,c,b,a}，低电平点亮（共阳极数码管）
-- 若实验箱是共阴极，把下面所有常量按位取反即可。
library ieee;
use ieee.std_logic_1164.all;

entity seg7 is
  port (
    bcd : in  std_logic_vector(3 downto 0);
    seg : out std_logic_vector(6 downto 0)
  );
end entity seg7;

architecture rtl of seg7 is
begin
  with bcd select
    seg <= "1000000" when "0000",  -- 0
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
