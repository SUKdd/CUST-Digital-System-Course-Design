-- disp_sel 仿真测试平台
-- 验证：SEL=0 显示 时:分:秒；SEL=1 显示 秒表 分:秒:百分秒；输出拆为 6 个 BCD
library ieee;
use ieee.std_logic_1164.all;

entity tb_disp_sel is
end entity tb_disp_sel;

architecture sim of tb_disp_sel is
  signal hour, min, sec : std_logic_vector(7 downto 0) := (others => '0');
  signal sw_q           : std_logic_vector(23 downto 0) := (others => '0');
  signal sel            : std_logic := '0';
  signal d5, d4, d3, d2, d1, d0 : std_logic_vector(3 downto 0);
  signal sim_end : std_logic := '0';   -- 仅用于在波形末尾留出时间余量
begin
  hour <= x"12"; min <= x"34"; sec <= x"56";
  sw_q <= x"595999";                 -- 秒表：59 分 59 秒 99

  dut : entity work.disp_sel
    port map (HOUR => hour, MIN => min, SEC => sec, SW_Q => sw_q, SEL => sel,
              D5 => d5, D4 => d4, D3 => d3, D2 => d2, D1 => d1, D0 => d0);

  process
  begin
    sel <= '0';                       -- 时钟显示：12 34 56
    wait for 80 ns;
    sel <= '1';                       -- 秒表显示：59 59 99
    wait for 80 ns;
    sel <= '0';                       -- 时钟显示
    wait for 80 ns;
    sel <= '1';                       -- 秒表显示
    wait for 80 ns;
    wait for 60 ns;
    sim_end <= '1';
    wait for 1 ns;
    wait;
  end process;
end architecture sim;
