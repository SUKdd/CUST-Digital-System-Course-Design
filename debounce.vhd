-- 按键消抖：两级同步 + 稳定计数，输出按下瞬间的一个时钟宽脉冲
library ieee;
use ieee.std_logic_1164.all;

entity debounce is
  generic (
    CLK_FREQ   : integer := 50000000;
    STABLE_MS  : integer := 20
  );
  port (
    clk       : in  std_logic;
    rst_n     : in  std_logic;
    key_in    : in  std_logic;   -- 高电平表示按下
    key_pulse : out std_logic;   -- 按下瞬间一个 clk 宽
    key_level : out std_logic    -- 消抖后的稳定电平
  );
end entity debounce;

architecture rtl of debounce is
  constant STABLE_CYCLES : integer := (CLK_FREQ / 1000) * STABLE_MS;
  signal sync0, sync1 : std_logic := '0';
  signal stable       : std_logic := '0';
  signal stable_d     : std_logic := '0';
  signal cnt          : integer range 0 to STABLE_CYCLES := 0;
begin

  process(clk, rst_n)
  begin
    if rst_n = '0' then
      sync0     <= '0';
      sync1     <= '0';
      stable    <= '0';
      stable_d  <= '0';
      cnt       <= 0;
      key_pulse <= '0';
    elsif rising_edge(clk) then
      sync0     <= key_in;
      sync1     <= sync0;
      key_pulse <= '0';

      if sync1 = stable then
        if cnt = STABLE_CYCLES then
          stable_d  <= stable;
          key_pulse <= stable and (not stable_d);
        else
          cnt <= cnt + 1;
        end if;
      else
        cnt    <= 0;
        stable <= sync1;
      end if;
    end if;
  end process;

  key_level <= stable;

end architecture rtl;
