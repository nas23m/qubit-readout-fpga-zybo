-- DIGITAL TWIN of qubit + resonator (rotating-frame toy model).
--  theta (16b, 32768 = pi): += drive*gain  (Rabi);  p1 = sin^2(theta/2)
--  T1: per cycle, prob 2^-t1_shift of jump theta->0 (not while reading out)
--  meas_start: collapse (random vs p1) -> theta = 0 or pi
--  readout: adc = ro_amp*(cos -/+ sin) (state 1/0) + uniform noise  (phase-shifted resonator)
--  adc_out is 3 cycles after sin_i/cos_i (pipelined for 100 MHz timing).
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all; use work.qubit_pkg.all;
entity qubit_sim is
  generic(SEED_A : std_logic_vector(31 downto 0) := x"1ACE1ACE"; SEED_B : std_logic_vector(31 downto 0) := x"C0FFEE11");
  port(clk, rst : in std_logic; drive : in signed(15 downto 0); gain : in unsigned(15 downto 0);
    t1_shift : in unsigned(4 downto 0); noise_shift : in unsigned(3 downto 0); ro_amp : in signed(15 downto 0);
    meas_start, ro_active : in std_logic; sin_i, cos_i : in signed(15 downto 0);
    adc_out : out signed(15 downto 0); theta_o : out unsigned(15 downto 0); state_o : out std_logic); end;
architecture rtl of qubit_sim is
  signal theta : unsigned(15 downto 0) := (others=>'0'); signal ms : std_logic := '0';
  signal ra, rb : std_logic_vector(31 downto 0); signal p1 : unsigned(15 downto 0); signal mask : unsigned(31 downto 0);
  -- readout pipeline
  signal sg_r    : signed(16 downto 0) := (others=>'0');
  signal prod_r  : signed(32 downto 0) := (others=>'0');
  signal noise_1, noise_2 : signed(15 downto 0) := (others=>'0');
begin
  u_a : entity work.lfsr generic map(SEED_A) port map(clk, rst, ra);
  u_b : entity work.lfsr generic map(SEED_B) port map(clk, rst, rb);
  p1   <= to_unsigned(32768 - to_integer(SIN_LUT(to_integer(theta(15 downto 6) + 256))), 16);
  mask <= shift_left(to_unsigned(1,32), to_integer(t1_shift)) - 1;
  theta_o <= theta; state_o <= ms;

  -- qubit state / Rabi / T1 / collapse
  process(clk)
    variable dth : signed(32 downto 0);
  begin if rising_edge(clk) then
    if rst='1' then theta <= (others=>'0'); ms <= '0';
    else
      if meas_start='1' then
        if unsigned(ra(15 downto 0)) < p1 then ms <= '1'; theta <= x"8000"; else ms <= '0'; theta <= x"0000"; end if;
      elsif ro_active='0' then
        dth := drive * signed('0' & gain);
        theta <= theta + unsigned(resize(shift_right(dth,16),16));
        if t1_shift /= 0 and theta /= 0 and (unsigned(rb) and mask) = 0 then theta <= (others=>'0'); end if;
      end if;
    end if;
  end if; end process;

  -- readout path: stage1 = sg/noise, stage2 = multiply, stage3 = add noise
  process(clk)
    variable sg : signed(16 downto 0);
  begin if rising_edge(clk) then
    -- stage 1
    if ro_active='1' then
      if ms='1' then sg := resize(cos_i,17) - resize(sin_i,17);
      else           sg := resize(cos_i,17) + resize(sin_i,17); end if;
    else
      sg := (others=>'0');
    end if;
    sg_r <= sg;
    if noise_shift >= 15 then
      noise_1 <= (others=>'0');          -- 15 = noiseless; never shift by the full width
    else
      noise_1 <= shift_right(signed(rb(31 downto 16)), to_integer(noise_shift) + 1);
    end if;
    -- stage 2
    prod_r  <= sg_r * ro_amp;
    noise_2 <= noise_1;
    -- stage 3
    if rst='1' then adc_out <= (others=>'0');
    else adc_out <= noise_2 + resize(shift_right(prod_r,16),16);
    end if;
  end if; end process;
end;