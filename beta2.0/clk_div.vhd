-- 时钟分频模块
-- 50MHz 板载时钟 -> 1Hz 走时使能（走时暂停时被屏蔽）、100Hz 秒表使能、约 500Hz 蜂鸣器音源
library ieee;
use ieee.std_logic_1164.all;

entity clk_div is
  port (
    CLK      : in  std_logic;   -- 50MHz 时钟
    PAUSE    : in  std_logic;   -- 走时暂停：1 = 暂停（屏蔽 1Hz 使能）
    EN_1HZ   : out std_logic;   -- 1Hz 单周期使能脉冲
    EN_100HZ : out std_logic;   -- 100Hz 单周期使能脉冲（秒表用）
    TONE     : out std_logic    -- 约 500Hz 方波（蜂鸣器音源）
  );
end entity clk_div;

architecture rtl of clk_div is
  constant N_1S   : integer := 49999999;   -- 1s   = 50_000_000 个时钟
  constant N_10MS : integer := 499999;     -- 10ms =    500_000 个时钟
  constant N_1MS  : integer := 49999;      -- 1ms  =     50_000 个时钟
  signal c_1s   : integer range 0 to N_1S   := 0;
  signal c_10ms : integer range 0 to N_10MS := 0;
  signal c_1ms  : integer range 0 to N_1MS  := 0;
  signal en1_r  : std_logic := '0';
  signal en100_r: std_logic := '0';
  signal tone_r : std_logic := '0';
begin

  process(CLK)
  begin
    if rising_edge(CLK) then
      en1_r   <= '0';
      en100_r <= '0';

      -- 1Hz：到 1s 时给一个脉冲；PAUSE=1 时不输出（走时暂停）
      if c_1s = N_1S then
        c_1s <= 0;
        if PAUSE = '0' then
          en1_r <= '1';
        end if;
      else
        c_1s <= c_1s + 1;
      end if;

      -- 100Hz：每 10ms 一个脉冲
      if c_10ms = N_10MS then
        c_10ms  <= 0;
        en100_r <= '1';
      else
        c_10ms <= c_10ms + 1;
      end if;

      -- 每 1ms 翻转一次 -> 500Hz 方波
      if c_1ms = N_1MS then
        c_1ms  <= 0;
        tone_r <= not tone_r;
      else
        c_1ms <= c_1ms + 1;
      end if;
    end if;
  end process;

  EN_1HZ   <= en1_r;
  EN_100HZ <= en100_r;
  TONE     <= tone_r;

end architecture rtl;
