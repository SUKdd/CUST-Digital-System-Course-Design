-- seg7_dec 仿真测试平台
-- 验证：BCD 0~9 -> 七段码（共阳极低有效），非法 BCD(A~F) -> 全 1 灭灯
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_seg7_dec is
end entity tb_seg7_dec;

architecture sim of tb_seg7_dec is
  signal bcd : std_logic_vector(3 downto 0) := "0000";
  signal seg : std_logic_vector(6 downto 0);
  signal sim_end : std_logic := '0';   -- 仅用于在波形末尾留出时间余量
begin
  dut : entity work.seg7_dec
    port map (BCD => bcd, SEG => seg);

  process
  begin
    for i in 0 to 15 loop
      bcd <= std_logic_vector(to_unsigned(i, 4));
      wait for 20 ns;
    end loop;
    wait for 20 ns;
    sim_end <= '1';
    wait for 1 ns;
    wait;
  end process;
end architecture sim;
