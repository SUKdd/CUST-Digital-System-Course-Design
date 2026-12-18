-- led_ctrl 仿真测试平台
-- 验证：LED 跟随 EQ；BEEP 仅在 EQ=1 时输出 TONE，EQ=0 时 BEEP=0
-- （TONE 用较快的方波代替约 500Hz 音源，便于在波形中观察）
library ieee;
use ieee.std_logic_1164.all;

entity tb_led_ctrl is
end entity tb_led_ctrl;

architecture sim of tb_led_ctrl is
  signal eq   : std_logic := '0';
  signal tone : std_logic := '0';
  signal led  : std_logic;
  signal beep : std_logic;
begin
  tone <= not tone after 10 ns;   -- 方波音源（示意）

  dut : entity work.led_ctrl
    port map (EQ => eq, TONE => tone, LED => led, BEEP => beep);

  process
  begin
    eq <= '1';                  -- 定时匹配：LED=1，BEEP 输出 TONE
    wait for 150 ns;
    eq <= '0';                  -- 不匹配：LED=0，BEEP=0
    wait for 150 ns;
    eq <= '1';                  -- 再次匹配
    wait for 150 ns;
    wait;
  end process;
end architecture sim;
