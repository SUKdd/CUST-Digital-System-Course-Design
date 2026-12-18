-- 键盘控制与状态机
-- 模式键 k_mode 循环：正常走时 -> 校时 -> 校分 -> 定闹时 -> 定闹分 -> 正常走时
-- k_inc 在当前模式下把对应 BCD 值加一并发出单拍 load；正常模式下作走时启停
-- k_run 控制秒表启停，k_rst 秒表清零
library ieee;
use ieee.std_logic_1164.all;
use work.clock_pkg.all;

entity key_ctrl is
  port (
    clk      : in  std_logic;
    rst_n    : in  std_logic;
    k_mode   : in  std_logic;
    k_inc    : in  std_logic;
    k_run    : in  std_logic;
    k_rst    : in  std_logic;
    cur_h    : in  std_logic_vector(7 downto 0);
    cur_m    : in  std_logic_vector(7 downto 0);
    cur_ah   : in  std_logic_vector(7 downto 0);
    cur_am   : in  std_logic_vector(7 downto 0);
    load_h   : out std_logic;
    load_m   : out std_logic;
    load_ah  : out std_logic;
    load_am  : out std_logic;
    din_h    : out std_logic_vector(7 downto 0) := "00000000";
    din_m    : out std_logic_vector(7 downto 0) := "00000000";
    din_ah   : out std_logic_vector(7 downto 0) := "00000000";
    din_am   : out std_logic_vector(7 downto 0) := "00000000";
    clk_pause: out std_logic;
    sw_run   : out std_logic;
    sw_reset : out std_logic;
    state    : out std_logic_vector(2 downto 0)
  );
end entity key_ctrl;

architecture rtl of key_ctrl is
  type state_t is (S_CLOCK, S_SET_H, S_SET_M, S_SET_AH, S_SET_AM);
  signal st        : state_t := S_CLOCK;
  signal run_reg   : std_logic := '0';
  signal pause_reg : std_logic := '0';
begin

  process(clk, rst_n)
  begin
    if rst_n = '0' then
      st         <= S_CLOCK;
      run_reg    <= '0';
      pause_reg  <= '0';
      load_h     <= '0';
      load_m     <= '0';
      load_ah    <= '0';
      load_am    <= '0';
      din_h      <= "00000000";
      din_m      <= "00000000";
      din_ah     <= "00000000";
      din_am     <= "00000000";
      sw_reset   <= '0';
    elsif rising_edge(clk) then
      load_h   <= '0';
      load_m   <= '0';
      load_ah  <= '0';
      load_am  <= '0';
      sw_reset <= '0';

      if k_mode = '1' then
        case st is
          when S_CLOCK => st <= S_SET_H;
          when S_SET_H => st <= S_SET_M;
          when S_SET_M => st <= S_SET_AH;
          when S_SET_AH => st <= S_SET_AM;
          when S_SET_AM => st <= S_CLOCK;
          when others   => st <= S_CLOCK;
        end case;
      end if;

      if k_inc = '1' then
        case st is
          when S_SET_H =>
            load_h <= '1';
            din_h  <= bcd_inc(cur_h, 2, 3, 0, 0);
          when S_SET_M =>
            load_m <= '1';
            din_m  <= bcd_inc(cur_m, 5, 9, 0, 0);
          when S_SET_AH =>
            load_ah <= '1';
            din_ah  <= bcd_inc(cur_ah, 2, 3, 0, 0);
          when S_SET_AM =>
            load_am <= '1';
            din_am  <= bcd_inc(cur_am, 5, 9, 0, 0);
          when others =>
            pause_reg <= not pause_reg;
        end case;
      end if;

      if k_run = '1' then
        run_reg <= not run_reg;
      end if;

      if k_rst = '1' then
        sw_reset <= '1';
        run_reg  <= '0';
      end if;
    end if;
  end process;

  clk_pause <= pause_reg;
  sw_run    <= run_reg;

  with st select
    state <= "000" when S_CLOCK,
             "001" when S_SET_H,
             "010" when S_SET_M,
             "011" when S_SET_AH,
             "100" when S_SET_AM,
             "000" when others;

end architecture rtl;
