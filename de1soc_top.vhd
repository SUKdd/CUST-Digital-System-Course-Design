-- DE1-SoC 顶层适配（Cyclone V SE 5CSEMA5F31C6）
-- DE1-SoC 的 6 个数码管为独立公共阳极（低有效），没有位选线；
-- 这里把原设计的动态扫描输出（HEX_SEG + HEX_DIG）展开成 6 组独立段码。
-- 复位：SW(9)；按键 KEY(3..0) 低有效；SW(3..0)、LEDR(4..0) 含义见 digital_clock。
library ieee;
use ieee.std_logic_1164.all;

entity de1soc_top is
  port (
    CLOCK_50 : in  std_logic;
    KEY      : in  std_logic_vector(3 downto 0);
    SW       : in  std_logic_vector(9 downto 0);
    LEDR     : out std_logic_vector(4 downto 0);
    HEX0     : out std_logic_vector(6 downto 0);
    HEX1     : out std_logic_vector(6 downto 0);
    HEX2     : out std_logic_vector(6 downto 0);
    HEX3     : out std_logic_vector(6 downto 0);
    HEX4     : out std_logic_vector(6 downto 0);
    HEX5     : out std_logic_vector(6 downto 0)
  );
end entity de1soc_top;

architecture rtl of de1soc_top is
  signal seg       : std_logic_vector(6 downto 0);
  signal dig_n     : std_logic_vector(5 downto 0);
  signal led_alarm : std_logic;
  signal led_mode  : std_logic_vector(2 downto 0);
  signal beep      : std_logic;
begin

  u_core : entity work.digital_clock
    port map (
      CLK_50M   => CLOCK_50,
      RST_N     => SW(9),
      KEY_N     => KEY,
      SW        => SW(3 downto 0),
      HEX_SEG   => seg,
      HEX_DIG   => dig_n,
      LED_ALARM => led_alarm,
      LED_MODE  => led_mode,
      BEEP      => beep,
      DBG_SEC   => open,
      DBG_MIN   => open,
      DBG_HOUR  => open,
      DBG_ALARM => open
    );

  -- 位选有效时输出段码，否则熄灭（全 1）
  HEX0 <= seg when dig_n(0) = '0' else "1111111";
  HEX1 <= seg when dig_n(1) = '0' else "1111111";
  HEX2 <= seg when dig_n(2) = '0' else "1111111";
  HEX3 <= seg when dig_n(3) = '0' else "1111111";
  HEX4 <= seg when dig_n(4) = '0' else "1111111";
  HEX5 <= seg when dig_n(5) = '0' else "1111111";

  LEDR(0) <= led_alarm;
  LEDR(1) <= led_mode(0);
  LEDR(2) <= led_mode(1);
  LEDR(3) <= led_mode(2);
  LEDR(4) <= beep;

end architecture rtl;
