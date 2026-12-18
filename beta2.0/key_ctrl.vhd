-- 键盘处理模块
-- 内部含 4 个 debounce 按键消抖 + 5 状态机 + 预置数据生成
--   KEY0：模式切换  正常 -> 校时 -> 校分 -> 定闹时 -> 定闹分 -> 正常
--   KEY1：设置模式下对应项加 1（发出 LOAD 脉冲 + 新数据 DIN）；正常模式下切换走时暂停/继续
--   KEY2：秒表启停切换
--   KEY3：秒表清零（同时停秒表）
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity key_ctrl is
  port (
    CLK      : in  std_logic;
    KEY0     : in  std_logic;                     -- 模式键（低有效）
    KEY1     : in  std_logic;                     -- 加 1 / 走时启停（低有效）
    KEY2     : in  std_logic;                     -- 秒表启停（低有效）
    KEY3     : in  std_logic;                     -- 秒表清零（低有效）
    CUR_H    : in  std_logic_vector(7 downto 0);  -- 当前小时（24 小时制 BCD）
    CUR_M    : in  std_logic_vector(7 downto 0);  -- 当前分钟 BCD
    CUR_AH   : in  std_logic_vector(7 downto 0);  -- 当前闹钟小时 BCD
    CUR_AM   : in  std_logic_vector(7 downto 0);  -- 当前闹钟分钟 BCD
    PAUSE    : out std_logic;                     -- 走时暂停标志
    SW_RUN   : out std_logic;                     -- 秒表运行标志
    SW_RESET : out std_logic;                     -- 秒表清零单脉冲
    LOAD_H   : out std_logic;                     -- 校时装载脉冲
    LOAD_M   : out std_logic;                     -- 校分装载脉冲
    LOAD_AH  : out std_logic;                     -- 定闹时装载脉冲
    LOAD_AM  : out std_logic;                     -- 定闹分装载脉冲
    DIN_H    : out std_logic_vector(7 downto 0);  -- 校时数据（24 小时制）
    DIN_H12  : out std_logic_vector(7 downto 0);  -- 校时数据（12 小时制）
    DIN_M    : out std_logic_vector(7 downto 0);  -- 校分数据
    DIN_AH   : out std_logic_vector(7 downto 0);  -- 定闹时数据
    DIN_AM   : out std_logic_vector(7 downto 0)   -- 定闹分数据
  );
end entity key_ctrl;

architecture rtl of key_ctrl is
  type state_t is (S_RUN, S_SET_H, S_SET_M, S_SET_AH, S_SET_AM);
  signal st : state_t := S_RUN;

  signal k_mode, k_inc, k_run, k_rst : std_logic;

  signal pause_r  : std_logic := '0';
  signal run_r    : std_logic := '0';
  signal sw_rst_r : std_logic := '0';
  signal load_h_r, load_m_r, load_ah_r, load_am_r : std_logic := '0';
  signal din_h_r, din_h12_r, din_m_r, din_ah_r, din_am_r : std_logic_vector(7 downto 0) := (others => '0');

  -- BCD 数加 1：到上限（max_tens, max_ones）后回绕到（init_tens, init_ones）
  function bcd_inc(v : std_logic_vector(7 downto 0);
                   max_tens, max_ones, init_tens, init_ones : integer) return std_logic_vector is
    variable t : integer range 0 to 9 := to_integer(unsigned(v(7 downto 4)));
    variable o : integer range 0 to 9 := to_integer(unsigned(v(3 downto 0)));
  begin
    if t = max_tens and o = max_ones then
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

  -- 24 小时制 BCD -> 12 小时制 BCD（0 点显示 12 点，13~23 -> 01~11）
  -- 用比较/加减小常数实现，避免"/10、mod 10"综合出除法器拉长组合路径
  function hour24_to12(v : std_logic_vector(7 downto 0)) return std_logic_vector is
    variable t : integer range 0 to 15;
    variable o : integer range 0 to 15;
  begin
    t := to_integer(unsigned(v(7 downto 4)));
    o := to_integer(unsigned(v(3 downto 0)));
    if t = 0 and o = 0 then
      return "00010010";                                        -- 00 -> 12
    elsif t = 1 and o <= 2 then
      return "0001" & std_logic_vector(to_unsigned(o, 4));      -- 10~12 -> 10~12
    elsif t = 1 then
      return "0000" & std_logic_vector(to_unsigned(o - 2, 4));  -- 13~19 -> 01~07
    elsif t = 2 and o <= 1 then
      return "0000" & std_logic_vector(to_unsigned(o + 8, 4));  -- 20~21 -> 08~09
    else
      return "0001" & std_logic_vector(to_unsigned(o - 2, 4));  -- 22~23 -> 10~11
    end if;
  end function;
begin

  u_db_mode : entity work.debounce port map (CLK => CLK, KEY_N => KEY0, KEY_P => k_mode);
  u_db_inc  : entity work.debounce port map (CLK => CLK, KEY_N => KEY1, KEY_P => k_inc);
  u_db_run  : entity work.debounce port map (CLK => CLK, KEY_N => KEY2, KEY_P => k_run);
  u_db_rst  : entity work.debounce port map (CLK => CLK, KEY_N => KEY3, KEY_P => k_rst);

  process(CLK)
    variable v8 : std_logic_vector(7 downto 0);
  begin
    if rising_edge(CLK) then
      load_h_r  <= '0';
      load_m_r  <= '0';
      load_ah_r <= '0';
      load_am_r <= '0';
      sw_rst_r  <= '0';

      if k_mode = '1' then
        case st is
          when S_RUN    => st <= S_SET_H;
          when S_SET_H  => st <= S_SET_M;
          when S_SET_M  => st <= S_SET_AH;
          when S_SET_AH => st <= S_SET_AM;
          when S_SET_AM => st <= S_RUN;
          when others   => st <= S_RUN;
        end case;
      end if;

      if k_inc = '1' then
        case st is
          when S_SET_H =>
            v8        := bcd_inc(CUR_H, 2, 3, 0, 0);
            load_h_r  <= '1';
            din_h_r   <= v8;
            din_h12_r <= hour24_to12(v8);
          when S_SET_M =>
            load_m_r <= '1';
            din_m_r  <= bcd_inc(CUR_M, 5, 9, 0, 0);
          when S_SET_AH =>
            load_ah_r <= '1';
            din_ah_r  <= bcd_inc(CUR_AH, 2, 3, 0, 0);
          when S_SET_AM =>
            load_am_r <= '1';
            din_am_r  <= bcd_inc(CUR_AM, 5, 9, 0, 0);
          when others =>
            pause_r <= not pause_r;   -- 正常走时状态：KEY1 切换暂停/继续
        end case;
      end if;

      if k_run = '1' then
        run_r <= not run_r;           -- 秒表启停
      end if;

      if k_rst = '1' then
        sw_rst_r <= '1';              -- 秒表清零
        run_r    <= '0';
      end if;
    end if;
  end process;

  PAUSE    <= pause_r;
  SW_RUN   <= run_r;
  SW_RESET <= sw_rst_r;
  LOAD_H   <= load_h_r;
  LOAD_M   <= load_m_r;
  LOAD_AH  <= load_ah_r;
  LOAD_AM  <= load_am_r;
  DIN_H    <= din_h_r;
  DIN_H12  <= din_h12_r;
  DIN_M    <= din_m_r;
  DIN_AH   <= din_ah_r;
  DIN_AM   <= din_am_r;

end architecture rtl;
