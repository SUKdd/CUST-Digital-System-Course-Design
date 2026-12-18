-- time_cmp 仿真测试平台
-- 验证：当前时间(CUR_H/CUR_M) 与 定时设定(SET_H/SET_M) 完全相等时 EQ=1，否则 EQ=0
library ieee;
use ieee.std_logic_1164.all;

entity tb_time_cmp is
end entity tb_time_cmp;

architecture sim of tb_time_cmp is
  signal cur_h, cur_m : std_logic_vector(7 downto 0) := x"12";
  signal set_h, set_m : std_logic_vector(7 downto 0) := x"12";
  signal eq           : std_logic;
  signal sim_end      : std_logic := '0';   -- 仅用于在波形末尾留出时间余量
begin
  dut : entity work.time_cmp
    port map (CUR_H => cur_h, CUR_M => cur_m, SET_H => set_h, SET_M => set_m, EQ => eq);

  process
  begin
    set_h <= x"12"; set_m <= x"35";
    cur_h <= x"12"; cur_m <= x"35";   -- 12:35 = 12:35 -> EQ=1
    wait for 50 ns;
    cur_m <= x"36";                   -- 分钟不等 -> 0
    wait for 40 ns;
    cur_m <= x"35"; cur_h <= x"13";   -- 小时不等 -> 0
    wait for 40 ns;
    cur_h <= x"11";                   -- 小时不等 -> 0
    wait for 40 ns;
    cur_h <= x"12";                   -- 再次相等 -> 1
    wait for 40 ns;
    set_h <= x"13";                   -- 设定小时变化 -> 0
    wait for 40 ns;
    cur_h <= x"13";                   -- 相等 -> 1
    wait for 40 ns;
    set_m <= x"36";                   -- 设定分钟变化 -> 0
    wait for 40 ns;
    cur_m <= x"36";                   -- 相等 -> 1
    wait for 100 ns;
    wait for 50 ns;
    sim_end <= '1';
    wait for 1 ns;
    wait;
  end process;
end architecture sim;
