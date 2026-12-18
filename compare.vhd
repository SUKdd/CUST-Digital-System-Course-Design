-- 数值比较器：当前 HHMM 与闹钟设定 HHMM 相等时给出 EQ
library ieee;
use ieee.std_logic_1164.all;

entity compare is
  generic (N : integer := 16);
  port (
    a  : in  std_logic_vector(N - 1 downto 0);
    b  : in  std_logic_vector(N - 1 downto 0);
    eq : out std_logic
  );
end entity compare;

architecture rtl of compare is
begin
  eq <= '1' when a = b else '0';
end architecture rtl;
