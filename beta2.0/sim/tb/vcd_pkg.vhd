-- 轻量 VCD 记录辅助包（供长仿真测试平台使用：只记录关心的信号，避免波形文件过大）
library ieee;
use ieee.std_logic_1164.all;
use std.textio.all;

package vcd_pkg is
  procedure wline(file f : text; constant s : in string);
end package vcd_pkg;

package body vcd_pkg is
  procedure wline(file f : text; constant s : in string) is
    variable l : line;
  begin
    write(l, s);
    writeline(f, l);
  end procedure;
end package body vcd_pkg;
