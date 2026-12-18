-- 按键消抖模块
-- 两级同步 + 20ms 稳定计数；按键按下瞬间输出一个时钟周期的高脉冲
library ieee;
use ieee.std_logic_1164.all;

entity debounce is
  port (
    CLK   : in  std_logic;
    KEY_N : in  std_logic;   -- 低有效按键输入（按下为 0）
    KEY_P : out std_logic    -- 按下瞬间输出单周期高脉冲
  );
end entity debounce;

architecture rtl of debounce is
  constant STABLE_CYCLES : integer := 1000000;  -- 50MHz x 20ms
  signal key_in   : std_logic;
  signal sync0    : std_logic := '0';
  signal sync1    : std_logic := '0';
  signal stable   : std_logic := '0';
  signal stable_d : std_logic := '0';
  signal cnt      : integer range 0 to STABLE_CYCLES := 0;
  signal pulse_r  : std_logic := '0';
begin

  key_in <= not KEY_N;

  process(CLK)
  begin
    if rising_edge(CLK) then
      sync0   <= key_in;
      sync1   <= sync0;
      pulse_r <= '0';

      if sync1 = stable then
        if cnt = STABLE_CYCLES then
          stable_d <= stable;
          pulse_r  <= stable and (not stable_d);
        else
          cnt <= cnt + 1;
        end if;
      else
        cnt    <= 0;
        stable <= sync1;
      end if;
    end if;
  end process;

  KEY_P <= pulse_r;

end architecture rtl;
