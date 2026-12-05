-- PL top (packaged as IP). Single clock domain = s_axi_aclk (100 MHz from PS FCLK0).
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all;
entity top is port(
  s_axi_aclk, s_axi_aresetn : in std_logic;
  s_axi_awaddr : in std_logic_vector(7 downto 0); s_axi_awvalid : in std_logic; s_axi_awready : out std_logic;
  s_axi_wdata : in std_logic_vector(31 downto 0); s_axi_wstrb : in std_logic_vector(3 downto 0);
  s_axi_wvalid : in std_logic; s_axi_wready : out std_logic;
  s_axi_bresp : out std_logic_vector(1 downto 0); s_axi_bvalid : out std_logic; s_axi_bready : in std_logic;
  s_axi_araddr : in std_logic_vector(7 downto 0); s_axi_arvalid : in std_logic; s_axi_arready : out std_logic;
  s_axi_rdata : out std_logic_vector(31 downto 0); s_axi_rresp : out std_logic_vector(1 downto 0);
  s_axi_rvalid : out std_logic; s_axi_rready : in std_logic;
  led : out std_logic_vector(3 downto 0)); end;
architecture rtl of top is
  signal clk, rst : std_logic;
  signal reg_waddr, reg_raddr : unsigned(5 downto 0); signal reg_wdata, reg_rdata : std_logic_vector(31 downto 0); signal reg_we : std_logic;
  -- config registers
  signal r_freq : unsigned(31 downto 0) := x"1999999A";            -- 10 MHz @ 100 MHz
  signal r_amp : signed(15 downto 0) := to_signed(16384,16);
  signal r_plen : unsigned(9 downto 0) := to_unsigned(64,10);
  signal r_win : unsigned(15 downto 0) := to_unsigned(400,16);
  signal r_thr : signed(31 downto 0) := (others=>'0');
  signal r_rcos : signed(15 downto 0) := (others=>'0');
  signal r_rsin : signed(15 downto 0) := to_signed(32767,16);
  signal r_shots : unsigned(15 downto 0) := to_unsigned(1,16);
  signal r_t1 : unsigned(4 downto 0) := to_unsigned(12,5);
  signal r_gain : unsigned(15 downto 0) := to_unsigned(10240,16);
  signal r_ns : unsigned(3 downto 0) := (others=>'0');
  signal r_roamp : signed(15 downto 0) := to_signed(4096,16);
  signal r_iaddr : unsigned(8 downto 0) := (others=>'0'); signal r_ilo, r_ihi : std_logic_vector(31 downto 0) := (others=>'0');
  signal r_eaddr : unsigned(9 downto 0) := (others=>'0'); signal r_edata : signed(15 downto 0) := (others=>'0');
  signal start_p, fifo_clr, fifo_pop, i_we, e_we : std_logic := '0';
  -- datapath
  signal sin_s, cos_s, cos_d, sin_d, adc_s, env_s, env_amp, pg_i, pg_q : signed(15 downto 0);
  signal cos_d1, cos_d2, sin_d1, sin_d2 : signed(15 downto 0) := (others=>'0');
  signal ea : unsigned(9 downto 0); signal pg_busy : std_logic;
  signal pc : unsigned(8 downto 0); signal ins : std_logic_vector(63 downto 0);
  signal play, acq, t_clr, seq_done, br_cond, busy, br_take, last_bit : std_logic;
  signal t_cnt : unsigned(47 downto 0);
  signal ro_cnt : unsigned(15 downto 0) := (others=>'0'); signal ro_active : std_logic;
  signal ib, qb, id, qd : signed(31 downto 0); signal dv, dv_q : std_logic;
  signal isum, qsum : signed(47 downto 0); signal idone : std_logic;
  signal d_valid, d_state : std_logic; signal d_i, d_q : signed(31 downto 0);
  signal f_dout : std_logic_vector(64 downto 0); signal f_cnt : unsigned(10 downto 0); signal f_full, f_empty : std_logic;
  signal done_s : std_logic := '0'; signal theta_dbg : unsigned(15 downto 0); signal qstate : std_logic;
  signal gen_start : std_logic;
begin
  clk <= s_axi_aclk; rst <= not s_axi_aresetn;

  u_axi : entity work.axi_regs port map(s_axi_aclk, s_axi_aresetn, s_axi_awaddr, s_axi_awvalid, s_axi_awready,
    s_axi_wdata, s_axi_wstrb, s_axi_wvalid, s_axi_wready, s_axi_bresp, s_axi_bvalid, s_axi_bready,
    s_axi_araddr, s_axi_arvalid, s_axi_arready, s_axi_rdata, s_axi_rresp, s_axi_rvalid, s_axi_rready,
    reg_waddr, reg_raddr, reg_wdata, reg_we, reg_rdata);

  -- register writes
  process(clk) begin if rising_edge(clk) then
    start_p <= '0'; fifo_clr <= '0'; fifo_pop <= '0'; i_we <= '0'; e_we <= '0';
    if i_we='1' then r_iaddr <= r_iaddr + 1; end if;
    if e_we='1' then r_eaddr <= r_eaddr + 1; end if;
    if rst='1' then null;
    elsif reg_we='1' then
      case to_integer(reg_waddr) is
        when 0  => start_p <= reg_wdata(0); fifo_clr <= reg_wdata(1);
        when 2  => r_freq <= unsigned(reg_wdata);
        when 3  => r_amp <= signed(reg_wdata(15 downto 0));
        when 4  => r_plen <= unsigned(reg_wdata(9 downto 0));
        when 5  => r_win <= unsigned(reg_wdata(15 downto 0));
        when 6  => r_thr <= signed(reg_wdata);
        when 7  => r_rcos <= signed(reg_wdata(15 downto 0));
        when 8  => r_rsin <= signed(reg_wdata(15 downto 0));
        when 9  => r_shots <= unsigned(reg_wdata(15 downto 0));
        when 14 => fifo_pop <= '1';
        when 15 => r_t1 <= unsigned(reg_wdata(4 downto 0));
        when 16 => r_gain <= unsigned(reg_wdata(15 downto 0));
        when 17 => r_ns <= unsigned(reg_wdata(3 downto 0));
        when 18 => r_roamp <= signed(reg_wdata(15 downto 0));
        when 19 => r_iaddr <= unsigned(reg_wdata(8 downto 0));
        when 20 => r_ilo <= reg_wdata;
        when 21 => r_ihi <= reg_wdata; i_we <= '1';
        when 22 => r_eaddr <= unsigned(reg_wdata(9 downto 0));
        when 23 => r_edata <= signed(reg_wdata(15 downto 0)); e_we <= '1';
        when others => null;
      end case;
    end if;
  end if; end process;

  -- register reads
  process(all) begin
    reg_rdata <= (others=>'0');
    case to_integer(reg_raddr) is
      when 1  => reg_rdata(3 downto 0) <= last_bit & f_full & done_s & busy;
      when 2  => reg_rdata <= std_logic_vector(r_freq);
      when 3  => reg_rdata(15 downto 0) <= std_logic_vector(r_amp);
      when 4  => reg_rdata(9 downto 0) <= std_logic_vector(r_plen);
      when 5  => reg_rdata(15 downto 0) <= std_logic_vector(r_win);
      when 6  => reg_rdata <= std_logic_vector(r_thr);
      when 7  => reg_rdata(15 downto 0) <= std_logic_vector(r_rcos);
      when 8  => reg_rdata(15 downto 0) <= std_logic_vector(r_rsin);
      when 9  => reg_rdata(15 downto 0) <= std_logic_vector(r_shots);
      when 10 => reg_rdata(10 downto 0) <= std_logic_vector(f_cnt);
      when 11 => reg_rdata <= f_dout(31 downto 0);
      when 12 => reg_rdata <= f_dout(63 downto 32);
      when 13 => reg_rdata(0) <= f_dout(64);
      when 15 => reg_rdata(4 downto 0) <= std_logic_vector(r_t1);
      when 16 => reg_rdata(15 downto 0) <= std_logic_vector(r_gain);
      when 17 => reg_rdata(3 downto 0) <= std_logic_vector(r_ns);
      when 18 => reg_rdata(15 downto 0) <= std_logic_vector(r_roamp);
      when 24 => reg_rdata <= x"51420001";
      when others => null;
    end case;
  end process;

  -- control
  u_seq : entity work.sequencer port map(clk, rst, start_p, ins, r_shots, d_valid, br_take, t_cnt, pc, play, acq, t_clr, seq_done, br_cond, busy);
  u_im  : entity work.instr_mem port map(clk=>clk, we=>i_we, waddr=>r_iaddr, raddr=>pc, din=>r_ihi & r_ilo, dout=>ins);
  u_tim : entity work.timing_ctrl port map(clk, rst, t_clr, busy, t_cnt);
  u_fb  : entity work.feedback_ctrl port map(clk, rst, t_clr, d_valid, d_state, br_cond, last_bit, br_take);
  process(clk) begin if rising_edge(clk) then
    if start_p='1' then done_s <= '0'; elsif seq_done='1' then done_s <= '1'; end if;
  end if; end process;

  -- drive path
  u_nco : entity work.nco_dds port map(clk, rst, t_clr, r_freq, (others=>'0'), sin_s, cos_s);
  u_em  : entity work.envelope_mem port map(clk, e_we, r_eaddr, ea, r_edata, env_s);
  gen_start <= play when r_plen /= 0 else '0';
  u_pg  : entity work.pulse_gen port map(clk, rst, gen_start, r_plen, r_amp, env_s, sin_s, cos_s, ea, env_amp, pg_i, pg_q, pg_busy);

  -- readout window
  process(clk) begin if rising_edge(clk) then
    if rst='1' then ro_cnt <= (others=>'0');
    elsif acq='1' then ro_cnt <= r_win;
    elsif ro_cnt /= 0 then ro_cnt <= ro_cnt - 1; end if;
    -- align carrier with ADC sample (qubit_sim readout latency = 3 cycles)
    cos_d1 <= cos_s;  cos_d2 <= cos_d1;  cos_d <= cos_d2;
    sin_d1 <= sin_s;  sin_d2 <= sin_d1;  sin_d  <= sin_d2;
  end if; end process;
  ro_active <= '1' when ro_cnt /= 0 else '0';

  -- digital twin replaces DAC -> qubit/resonator -> ADC
  u_qs  : entity work.qubit_sim port map(clk, rst, env_amp, r_gain, r_t1, r_ns, r_roamp, acq, ro_active, sin_s, cos_s, adc_s, theta_dbg, qstate);

  -- readout chain
  u_dm  : entity work.demod port map(clk, adc_s, cos_d, sin_d, ib, qb);
  u_fi  : entity work.fir_decimator generic map(2) port map(clk, rst, ib, '1', id, dv);
  u_fq  : entity work.fir_decimator generic map(2) port map(clk, rst, qb, '1', qd, dv_q);
  u_int : entity work.iq_integrator port map(clk, rst, acq, id, qd, dv, shift_right(r_win, 2), isum, qsum, idone);
  u_dis : entity work.discriminator port map(clk, rst, idone, isum, qsum, r_rcos, r_rsin, r_thr, d_valid, d_state, d_i, d_q);
  u_ff  : entity work.fifo_result port map(clk, rst, fifo_clr, d_valid, fifo_pop, d_state & std_logic_vector(d_q) & std_logic_vector(d_i), f_dout, f_cnt, f_full, f_empty);

  led <= (3 => not f_empty, 2 => last_bit, 1 => done_s, 0 => busy);
end;