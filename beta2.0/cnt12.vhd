-- 12 进制可预置计数器（01~12）
-- 上电初值为 12；LOAD=1 时同步装入 DIN；EN=1 时加 1；12 后回 01；12 且 EN=1 时 COUT 为高
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity cnt12 is
  port (
    CLK  : in  std_logic;
    EN   : in  std_logic;
    LOAD : in  std_logic;
    DIN  : in  std_logic_vector(7 downto 0);
    Q    : out std_logic_vector(7 downto 0);
    COUT : out std_logic
  );
end entity cnt12;

architecture rtl of cnt12 is
  signal tens : integer range 0 to 9 := 1;
  signal ones : integer range 0 to 9 := 2;
begin

  process(CLK)
  begin
    if rising_edge(CLK) then
      if LOAD = '1' then
        tens <= to_integer(unsigned(DIN(7 downto 4)));
        ones <= to_integer(unsigned(DIN(3 downto 0)));
      elsif EN = '1' then
        if tens = 1 and ones = 2 then
          tens <= 0;
          ones <= 1;
        elsif ones = 9 then
          tens <= tens + 1;
          ones <= 0;
        else
          ones <= ones + 1;
        end if;
      end if;
    end if;
  end process;

  Q    <= std_logic_vector(to_unsigned(tens, 4)) & std_logic_vector(to_unsigned(ones, 4));
  COUT <= '1' when (EN = '1' and tens = 1 and ones = 2) else '0';

end architecture rtl;
