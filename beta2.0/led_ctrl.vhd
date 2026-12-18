-- LED 控制模块
-- 定时比较相等（EQ=1）时点亮指示 LED，并让蜂鸣器输出 500Hz 方波
library ieee;
use ieee.std_logic_1164.all;

entity led_ctrl is
  port (
    EQ   : in  std_logic;   -- 定时比较结果
    TONE : in  std_logic;   -- 500Hz 音源
    LED  : out std_logic;   -- 指示 LED
    BEEP : out std_logic    -- 蜂鸣器
  );
end entity led_ctrl;

architecture rtl of led_ctrl is
begin

  LED  <= EQ;
  BEEP <= TONE when EQ = '1' else '0';

end architecture rtl;
