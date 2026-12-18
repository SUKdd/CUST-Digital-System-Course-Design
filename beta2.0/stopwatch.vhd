-- 秒表模块
-- 百分秒（两位十进制 00~99，由两个 cnt10 级联）+ 秒（cnt60）+ 分（cnt60）
-- Q(23..16)=分，Q(15..8)=秒，Q(7..0)=百分秒
-- EN_100HZ 为 100Hz 使能脉冲；RUN=1 计数；RESET=1 清零（由各计数器 LOAD 端实现同步清零）
library ieee;
use ieee.std_logic_1164.all;

entity stopwatch is
  port (
    CLK      : in  std_logic;
    EN_100HZ : in  std_logic;
    RUN      : in  std_logic;
    RESET    : in  std_logic;
    Q        : out std_logic_vector(23 downto 0)
  );
end entity stopwatch;

architecture rtl of stopwatch is
  signal cc_lo  : std_logic_vector(3 downto 0);
  signal cc_hi  : std_logic_vector(3 downto 0);
  signal ss     : std_logic_vector(7 downto 0);
  signal mm     : std_logic_vector(7 downto 0);
  signal co_cc0 : std_logic;
  signal co_cc1 : std_logic;
  signal co_ss  : std_logic;
begin

  -- 百分秒个位（十进制）
  u_cc0 : entity work.cnt10
    port map (
      CLK  => CLK,
      EN   => (EN_100HZ and RUN),
      LOAD => RESET,
      DIN  => "0000",
      Q    => cc_lo,
      COUT => co_cc0
    );

  -- 百分秒十位（十进制）
  u_cc1 : entity work.cnt10
    port map (
      CLK  => CLK,
      EN   => co_cc0,
      LOAD => RESET,
      DIN  => "0000",
      Q    => cc_hi,
      COUT => co_cc1
    );

  -- 秒（60 进制）
  u_sec : entity work.cnt60
    port map (
      CLK  => CLK,
      EN   => co_cc1,
      LOAD => RESET,
      DIN  => "00000000",
      Q    => ss,
      COUT => co_ss
    );

  -- 分（60 进制）
  u_min : entity work.cnt60
    port map (
      CLK  => CLK,
      EN   => co_ss,
      LOAD => RESET,
      DIN  => "00000000",
      Q    => mm,
      COUT => open
    );

  Q <= mm & ss & cc_hi & cc_lo;

end architecture rtl;
