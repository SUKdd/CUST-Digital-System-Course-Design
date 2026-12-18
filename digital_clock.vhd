-- 多功能电子时钟顶层（VHDL 可综合，单时钟域 + 时钟使能）
-- 功能：时/分/秒计数、校时、12/24 小时制、闹钟定时与 LED/蜂鸣器提示、
--       秒表（百分秒）、走时启停、6 位数码管动态扫描、按键消抖
-- 适配任务书：基于 VHDL + Quartus Prime + Cyclone V 的电子时钟设计
library ieee;
use ieee.std_logic_1164.all;
use work.clock_pkg.all;

entity digital_clock is
  generic (
    CLK_FREQ : integer := 50000000   -- 实验箱晶振频率，仿真可改小
  );
  port (
    CLK_50M   : in  std_logic;
    RST_N     : in  std_logic;                      -- 低有效复位
    KEY_N     : in  std_logic_vector(3 downto 0);   -- 低有效按键
                                                    -- 0=模式 1=加/启停 2=秒表启停 3=秒表清零
    SW        : in  std_logic_vector(3 downto 0);   -- 0=12/24h 1=闹钟使能 2=时钟/秒表 3=备用
    HEX_SEG   : out std_logic_vector(6 downto 0);   -- 低有效段码 g..a
    HEX_DIG   : out std_logic_vector(5 downto 0);   -- 低有效位选
    LED_ALARM : out std_logic;
    LED_MODE  : out std_logic_vector(2 downto 0);
    BEEP      : out std_logic;
    -- 调试输出：仿真波形直接看时分秒，便于截图放进报告；上板时可留空不接
    DBG_SEC   : out std_logic_vector(7 downto 0);
    DBG_MIN   : out std_logic_vector(7 downto 0);
    DBG_HOUR  : out std_logic_vector(7 downto 0);
    DBG_ALARM : out std_logic
  );
end entity digital_clock;

architecture rtl of digital_clock is
  signal en_1hz, en_100hz, en_1khz, clk_1hz_s : std_logic;
  signal key_raw, key_pulse, key_level : std_logic_vector(3 downto 0);
  signal sec, min, h24, h12, ah, am : std_logic_vector(7 downto 0);
  signal co_sec, co_min             : std_logic;
  signal hour_sel                   : std_logic_vector(7 downto 0);
  signal disp_clk, disp, sw_q       : std_logic_vector(23 downto 0);
  signal alarm_set                  : std_logic_vector(15 downto 0);
  signal load_h, load_m, load_ah, load_am : std_logic;
  signal din_h, din_m, din_ah, din_am     : std_logic_vector(7 downto 0);
  signal hour12_din                 : std_logic_vector(7 downto 0);
  signal clk_pause, sw_run, sw_reset: std_logic;
  signal state                      : std_logic_vector(2 downto 0);
  signal alarm_eq, alarm_trig       : std_logic;
begin

  key_raw       <= not KEY_N;
  disp_clk      <= hour_sel & min & sec;
  alarm_set     <= ah & am;
  hour12_din    <= hour24_to12(din_h);
  alarm_trig    <= '1' when (SW(1) = '1' and alarm_eq = '1' and sec = "00000000") else '0';

  u_div : entity work.clk_div
    generic map (CLK_FREQ => CLK_FREQ)
    port map (clk => CLK_50M, rst_n => RST_N,
              en_1hz => en_1hz, en_100hz => en_100hz,
              en_1khz => en_1khz, clk_1hz => clk_1hz_s);

  gen_keys : for i in 0 to 3 generate
    u_db : entity work.debounce
      generic map (CLK_FREQ => CLK_FREQ, STABLE_MS => 20)
      port map (clk => CLK_50M, rst_n => RST_N, key_in => key_raw(i),
                key_pulse => key_pulse(i), key_level => key_level(i));
  end generate;

  u_key : entity work.key_ctrl
    port map (clk => CLK_50M, rst_n => RST_N,
              k_mode => key_pulse(0), k_inc => key_pulse(1),
              k_run  => key_pulse(2), k_rst  => key_pulse(3),
              cur_h  => h24, cur_m  => min, cur_ah => ah, cur_am => am,
              load_h => load_h, load_m => load_m,
              load_ah => load_ah, load_am => load_am,
              din_h => din_h, din_m => din_m,
              din_ah => din_ah, din_am => din_am,
              clk_pause => clk_pause, sw_run => sw_run,
              sw_reset => sw_reset, state => state);

  -- 秒 -> 分 -> 时 进位链
  u_sec : entity work.bcd_cnt
    generic map (MAX_TENS => 5, MAX_ONES => 9, INIT_TENS => 0, INIT_ONES => 0)
    port map (clk => CLK_50M, rst_n => RST_N,
              en => en_1hz and (not clk_pause), load => '0',
              din => "00000000", q => sec, cout => co_sec);

  u_min : entity work.bcd_cnt
    generic map (MAX_TENS => 5, MAX_ONES => 9, INIT_TENS => 0, INIT_ONES => 0)
    port map (clk => CLK_50M, rst_n => RST_N,
              en => co_sec and (not clk_pause), load => load_m,
              din => din_m, q => min, cout => co_min);

  u_h24 : entity work.bcd_cnt
    generic map (MAX_TENS => 2, MAX_ONES => 3, INIT_TENS => 0, INIT_ONES => 0)
    port map (clk => CLK_50M, rst_n => RST_N,
              en => co_min and (not clk_pause), load => load_h,
              din => din_h, q => h24, cout => open);

  u_h12 : entity work.bcd_cnt
    generic map (MAX_TENS => 1, MAX_ONES => 2, INIT_TENS => 0, INIT_ONES => 1)
    port map (clk => CLK_50M, rst_n => RST_N,
              en => co_min and (not clk_pause), load => load_h,
              din => hour12_din, q => h12, cout => open);

  -- 闹钟设定寄存器：EN 恒 0，只在 load 时更新
  u_ah : entity work.bcd_cnt
    generic map (MAX_TENS => 2, MAX_ONES => 3, INIT_TENS => 0, INIT_ONES => 0)
    port map (clk => CLK_50M, rst_n => RST_N, en => '0', load => load_ah,
              din => din_ah, q => ah, cout => open);

  u_am : entity work.bcd_cnt
    generic map (MAX_TENS => 5, MAX_ONES => 9, INIT_TENS => 0, INIT_ONES => 0)
    port map (clk => CLK_50M, rst_n => RST_N, en => '0', load => load_am,
              din => din_am, q => am, cout => open);

  u_hour_mux : entity work.mux2
    generic map (N => 8)
    port map (a => h24, b => h12, sel => SW(0), y => hour_sel);

  u_stopwatch : entity work.stopwatch
    port map (clk => CLK_50M, rst_n => RST_N, en_100hz => en_100hz,
              run => sw_run, reset => sw_reset, q => sw_q);

  u_disp_mux : entity work.mux2
    generic map (N => 24)
    port map (a => disp_clk, b => sw_q, sel => SW(2), y => disp);

  u_cmp : entity work.compare
    generic map (N => 16)
    port map (a => disp_clk(23 downto 8), b => alarm_set, eq => alarm_eq);

  u_scan : entity work.scan6
    port map (clk => CLK_50M, rst_n => RST_N, en_scan => en_1khz,
              din => disp, seg => HEX_SEG, dig_n => HEX_DIG);

  u_beep : entity work.beep_ctrl
    port map (clk => CLK_50M, rst_n => RST_N, en_1khz => en_1khz,
              trig => alarm_trig, beep => BEEP, led => LED_ALARM);

  LED_MODE  <= state;
  DBG_SEC   <= sec;
  DBG_MIN   <= min;
  DBG_HOUR  <= hour_sel;
  DBG_ALARM <= alarm_eq;

end architecture rtl;
