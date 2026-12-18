-- 时钟与定时时间比较模块
-- 当前显示的小时、分钟与定时（闹钟）设定值相等时 EQ 输出高电平
library ieee;
use ieee.std_logic_1164.all;

entity time_cmp is
  port (
    CUR_H : in  std_logic_vector(7 downto 0);  -- 当前显示小时 BCD
    CUR_M : in  std_logic_vector(7 downto 0);  -- 当前分钟 BCD
    SET_H : in  std_logic_vector(7 downto 0);  -- 定时小时 BCD
    SET_M : in  std_logic_vector(7 downto 0);  -- 定时分钟 BCD
    EQ    : out std_logic
  );
end entity time_cmp;

architecture rtl of time_cmp is
begin

  EQ <= '1' when (CUR_H = SET_H and CUR_M = SET_M) else '0';

end architecture rtl;
