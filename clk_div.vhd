-- 时钟分频/使能脉冲产生器
-- 说明：en_* 是 50MHz 单周期使能脉冲，用作各计数器的 EN，避免多时钟域。
--       clk_1hz 是真实 1Hz 方波，可给 LED / 蜂鸣器等低速外设。
library ieee;
use ieee.std_logic_1164.all;

entity clk_div is
  generic (
    CLK_FREQ : integer := 50000000   -- 板载晶振频率(Hz)，仿真可改小
  );
  port (
    clk      : in  std_logic;
    rst_n    : in  std_logic;
    en_1hz   : out std_logic;
    en_100hz : out std_logic;
    en_1khz  : out std_logic;
    clk_1hz  : out std_logic
  );
end entity clk_div;

architecture rtl of clk_div is
  constant DIV_1HZ   : integer := CLK_FREQ;
  constant DIV_100HZ : integer := CLK_FREQ / 100;
  constant DIV_1KHZ  : integer := CLK_FREQ / 1000;
  signal c1   : integer range 0 to DIV_1HZ - 1   := 0;
  signal c100 : integer range 0 to DIV_100HZ - 1 := 0;
  signal c1k  : integer range 0 to DIV_1KHZ - 1  := 0;
  signal half : std_logic := '0';
begin

  process(clk, rst_n)
  begin
    if rst_n = '0' then
      c1       <= 0;
      c100     <= 0;
      c1k      <= 0;
      half     <= '0';
      en_1hz   <= '0';
      en_100hz <= '0';
      en_1khz  <= '0';
    elsif rising_edge(clk) then
      en_1hz   <= '0';
      en_100hz <= '0';
      en_1khz  <= '0';

      if c1k = DIV_1KHZ - 1 then
        c1k     <= 0;
        en_1khz <= '1';
      else
        c1k <= c1k + 1;
      end if;

      if c100 = DIV_100HZ - 1 then
        c100     <= 0;
        en_100hz <= '1';
      else
        c100 <= c100 + 1;
      end if;

      if c1 = DIV_1HZ - 1 then
        c1     <= 0;
        en_1hz <= '1';
        half   <= not half;
      else
        c1 <= c1 + 1;
        if c1 = DIV_1HZ / 2 - 1 then
          half <= not half;
        end if;
      end if;
    end if;
  end process;

  clk_1hz <= half;

end architecture rtl;
