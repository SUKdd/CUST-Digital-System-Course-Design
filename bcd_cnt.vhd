-- 通用可预置 BCD 计数器
-- 一个实体覆盖任务书里 10/6/60/24/12 进制全部计数器：改 generic 即可。
--   MAX_TENS / MAX_ONES : 计数上限的十位、个位（如 60 进制写成 5,9）
--   INIT_TENS/INIT_ONES : 回绕初值（24 进制 0,0；12 进制 0,1）
--   cout 为组合进位：秒=59 且 EN=1 时立刻为 1，保证级联在同一拍生效。
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity bcd_cnt is
  generic (
    MAX_TENS  : integer := 5;
    MAX_ONES  : integer := 9;
    INIT_TENS : integer := 0;
    INIT_ONES : integer := 0
  );
  port (
    clk   : in  std_logic;
    rst_n : in  std_logic;
    en    : in  std_logic;
    load  : in  std_logic;
    din   : in  std_logic_vector(7 downto 0);  -- 压缩 BCD：高 4 位十位
    q     : out std_logic_vector(7 downto 0);
    cout  : out std_logic
  );
end entity bcd_cnt;

architecture rtl of bcd_cnt is
  signal qh : integer range 0 to 9 := INIT_TENS;
  signal ql : integer range 0 to 9 := INIT_ONES;
begin

  process(clk, rst_n)
  begin
    if rst_n = '0' then
      qh <= INIT_TENS;
      ql <= INIT_ONES;
    elsif rising_edge(clk) then
      if load = '1' then
        qh <= to_integer(unsigned(din(7 downto 4)));
        ql <= to_integer(unsigned(din(3 downto 0)));
      elsif en = '1' then
        if (qh = MAX_TENS and ql = MAX_ONES) then
          qh <= INIT_TENS;
          ql <= INIT_ONES;
        elsif ql = 9 then
          qh <= qh + 1;
          ql <= 0;
        else
          ql <= ql + 1;
        end if;
      end if;
    end if;
  end process;

  q    <= std_logic_vector(to_unsigned(qh, 4)) & std_logic_vector(to_unsigned(ql, 4));
  cout <= '1' when (en = '1' and qh = MAX_TENS and ql = MAX_ONES) else '0';

end architecture rtl;
