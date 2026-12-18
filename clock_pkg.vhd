-- BCD 工具包：加一、24 小时转 12 小时
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

package clock_pkg is
  function bcd_inc(v         : std_logic_vector(7 downto 0);
                   max_tens  : integer;
                   max_ones  : integer;
                   init_tens : integer;
                   init_ones : integer) return std_logic_vector;

  function hour24_to12(v : std_logic_vector(7 downto 0)) return std_logic_vector;
end package clock_pkg;

package body clock_pkg is

  function bcd_inc(v         : std_logic_vector(7 downto 0);
                   max_tens  : integer;
                   max_ones  : integer;
                   init_tens : integer;
                   init_ones : integer) return std_logic_vector is
    variable t : integer range 0 to 9 := to_integer(unsigned(v(7 downto 4)));
    variable o : integer range 0 to 9 := to_integer(unsigned(v(3 downto 0)));
  begin
    if (t = max_tens and o = max_ones) then
      t := init_tens;
      o := init_ones;
    elsif o = 9 then
      t := t + 1;
      o := 0;
    else
      o := o + 1;
    end if;
    return std_logic_vector(to_unsigned(t, 4)) & std_logic_vector(to_unsigned(o, 4));
  end function;

  function hour24_to12(v : std_logic_vector(7 downto 0)) return std_logic_vector is
    variable t  : integer range 0 to 9  := to_integer(unsigned(v(7 downto 4)));
    variable o  : integer range 0 to 9  := to_integer(unsigned(v(3 downto 0)));
    variable h  : integer range 0 to 23 := 0;
    variable rt : integer range 0 to 1  := 0;
    variable ro : integer range 0 to 9  := 0;
  begin
    h := t * 10 + o;
    if h = 0 then
      h := 12;
    elsif h > 12 then
      h := h - 12;
    end if;
    if h >= 10 then
      rt := 1;
      ro := h - 10;
    else
      rt := 0;
      ro := h;
    end if;
    return std_logic_vector(to_unsigned(rt, 4)) & std_logic_vector(to_unsigned(ro, 4));
  end function;

end package body;
