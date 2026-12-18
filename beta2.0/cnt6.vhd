-- 6 进制可预置计数器（0~5）
-- LOAD=1 时同步装入 DIN；EN=1 时每个时钟加 1；计到 5 且 EN=1 时 COUT 为高（组合进位）
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity cnt6 is
  port (
    CLK  : in  std_logic;
    EN   : in  std_logic;
    LOAD : in  std_logic;
    DIN  : in  std_logic_vector(3 downto 0);
    Q    : out std_logic_vector(3 downto 0);
    COUT : out std_logic
  );
end entity cnt6;

architecture rtl of cnt6 is
  signal cnt : integer range 0 to 5 := 0;
begin

  process(CLK)
  begin
    if rising_edge(CLK) then
      if LOAD = '1' then
        cnt <= to_integer(unsigned(DIN));
      elsif EN = '1' then
        if cnt = 5 then
          cnt <= 0;
        else
          cnt <= cnt + 1;
        end if;
      end if;
    end if;
  end process;

  Q    <= std_logic_vector(to_unsigned(cnt, 4));
  COUT <= '1' when (EN = '1' and cnt = 5) else '0';

end architecture rtl;
