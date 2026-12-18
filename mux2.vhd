-- 二选一数据选择器：12/24 小时切换、时钟/秒表显示切换都用这个
library ieee;
use ieee.std_logic_1164.all;

entity mux2 is
  generic (N : integer := 8);
  port (
    a   : in  std_logic_vector(N - 1 downto 0);
    b   : in  std_logic_vector(N - 1 downto 0);
    sel : in  std_logic;
    y   : out std_logic_vector(N - 1 downto 0)
  );
end entity mux2;

architecture rtl of mux2 is
begin
  y <= a when sel = '0' else b;
end architecture rtl;
