-- 秒表与时钟切换模块
-- SEL=0 显示时钟（时 分 秒），SEL=1 显示秒表（分 秒 百分秒）
-- 输出拆成 6 个 4 位 BCD：D5 D4 = 高两位，D0 = 最低位（分别送 6 个七段译码器）
library ieee;
use ieee.std_logic_1164.all;

entity disp_sel is
  port (
    HOUR : in  std_logic_vector(7 downto 0);   -- 当前显示小时（12/24 选择后）
    MIN  : in  std_logic_vector(7 downto 0);   -- 分钟
    SEC  : in  std_logic_vector(7 downto 0);   -- 秒
    SW_Q : in  std_logic_vector(23 downto 0);  -- 秒表输出 分 秒 百分秒
    SEL  : in  std_logic;                      -- 0=时钟 1=秒表
    D5   : out std_logic_vector(3 downto 0);
    D4   : out std_logic_vector(3 downto 0);
    D3   : out std_logic_vector(3 downto 0);
    D2   : out std_logic_vector(3 downto 0);
    D1   : out std_logic_vector(3 downto 0);
    D0   : out std_logic_vector(3 downto 0)
  );
end entity disp_sel;

architecture rtl of disp_sel is
  signal disp : std_logic_vector(23 downto 0);
begin

  disp <= (HOUR & MIN & SEC) when SEL = '0' else SW_Q;

  D5 <= disp(23 downto 20);
  D4 <= disp(19 downto 16);
  D3 <= disp(15 downto 12);
  D2 <= disp(11 downto 8);
  D1 <= disp(7 downto 4);
  D0 <= disp(3 downto 0);

end architecture rtl;
