-- 60 进制可预置计数器（00~59）
-- 由 cnt10（个位）与 cnt6（十位）级联组成：个位 EN 由外部 EN 驱动，十位 EN 取个位进位
-- DIN(7..4)=十位 BCD，DIN(3..0)=个位 BCD；LOAD=1 同步装入
library ieee;
use ieee.std_logic_1164.all;

entity cnt60 is
  port (
    CLK  : in  std_logic;
    EN   : in  std_logic;
    LOAD : in  std_logic;
    DIN  : in  std_logic_vector(7 downto 0);
    Q    : out std_logic_vector(7 downto 0);
    COUT : out std_logic
  );
end entity cnt60;

architecture rtl of cnt60 is
  signal co_ones : std_logic;
  signal q_ones  : std_logic_vector(3 downto 0);
  signal q_tens  : std_logic_vector(3 downto 0);
begin

  u_ones : entity work.cnt10
    port map (
      CLK  => CLK,
      EN   => EN,
      LOAD => LOAD,
      DIN  => DIN(3 downto 0),
      Q    => q_ones,
      COUT => co_ones
    );

  u_tens : entity work.cnt6
    port map (
      CLK  => CLK,
      EN   => co_ones,
      LOAD => LOAD,
      DIN  => DIN(7 downto 4),
      Q    => q_tens,
      COUT => COUT
    );

  Q <= q_tens & q_ones;

end architecture rtl;
