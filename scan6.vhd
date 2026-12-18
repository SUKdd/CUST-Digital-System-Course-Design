-- 6 位数码管动态扫描
-- din(23 downto 0) 从高到低依次为 时分秒 的 6 个 BCD 数字
-- dig_n 为低有效位选，seg 为低有效段码
library ieee;
use ieee.std_logic_1164.all;

entity scan6 is
  port (
    clk     : in  std_logic;
    rst_n   : in  std_logic;
    en_scan : in  std_logic;                     -- 1kHz 单周期使能
    din     : in  std_logic_vector(23 downto 0);
    seg     : out std_logic_vector(6 downto 0);
    dig_n   : out std_logic_vector(5 downto 0)
  );
end entity scan6;

architecture rtl of scan6 is
  signal idx : integer range 0 to 5 := 0;
  signal cur : std_logic_vector(3 downto 0);
begin

  process(clk, rst_n)
  begin
    if rst_n = '0' then
      idx <= 0;
    elsif rising_edge(clk) then
      if en_scan = '1' then
        if idx = 5 then
          idx <= 0;
        else
          idx <= idx + 1;
        end if;
      end if;
    end if;
  end process;

  process(idx, din)
  begin
    case idx is
      when 0 => cur <= din(3 downto 0);    -- 秒个位
      when 1 => cur <= din(7 downto 4);    -- 秒十位
      when 2 => cur <= din(11 downto 8);   -- 分个位
      when 3 => cur <= din(15 downto 12);  -- 分十位
      when 4 => cur <= din(19 downto 16);  -- 时个位
      when 5 => cur <= din(23 downto 20);  -- 时十位
      when others => cur <= "1111";
    end case;
  end process;

  u_seg : entity work.seg7
    port map (bcd => cur, seg => seg);

  with idx select
    dig_n <= "111110" when 0,
             "111101" when 1,
             "111011" when 2,
             "110111" when 3,
             "101111" when 4,
             "011111" when others;

end architecture rtl;
