-- alarm_reg 仿真测试平台
-- 验证：LOAD_AH 上升沿所在时钟沿装入 DIN_AH；LOAD_AM 装入 DIN_AM；无 LOAD 时保持
library ieee;
use ieee.std_logic_1164.all;

entity tb_alarm_reg is
end entity tb_alarm_reg;

architecture sim of tb_alarm_reg is
  signal clk     : std_logic := '0';
  signal load_ah : std_logic := '0';
  signal din_ah  : std_logic_vector(7 downto 0) := (others => '0');
  signal load_am : std_logic := '0';
  signal din_am  : std_logic_vector(7 downto 0) := (others => '0');
  signal ah, am  : std_logic_vector(7 downto 0);
begin
  clk <= not clk after 10 ns;   -- 50 MHz

  dut : entity work.alarm_reg
    port map (CLK => clk, LOAD_AH => load_ah, DIN_AH => din_ah,
              LOAD_AM => load_am, DIN_AM => din_am, AH => ah, AM => am);

  process
  begin
    -- 0~40ns：复位值 00:00
    wait for 40 ns;
    load_ah <= '1'; din_ah <= x"07";   -- 40ns：装入定时小时 07（50ns 沿）
    wait for 20 ns;
    load_ah <= '0'; din_ah <= x"00";   -- 60ns：撤销装载并改数据，AH 保持 07
    wait for 40 ns;
    load_am <= '1'; din_am <= x"30";   -- 100ns：装入定时分钟 30（110ns 沿）
    wait for 20 ns;
    load_am <= '0';                    -- 120ns
    wait for 40 ns;
    din_am <= x"59";                   -- 160ns：无 LOAD，AM 保持 30
    wait for 40 ns;
    load_ah <= '1'; din_ah <= x"12";   -- 200ns：同时装入 AH=12
    load_am <= '1'; din_am <= x"45";   --        AM=45（210ns 沿）
    wait for 20 ns;
    load_ah <= '0'; load_am <= '0';    -- 220ns
    wait for 100 ns;
    wait;
  end process;
end architecture sim;
