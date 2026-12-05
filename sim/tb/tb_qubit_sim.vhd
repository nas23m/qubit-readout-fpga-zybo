-- Digital twin checks: Rabi drive -> |1>, ground stays |0>, T1 decay, noiseless readout levels
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all; use std.env.all;
entity tb_qubit_sim is end;
architecture sim of tb_qubit_sim is
  signal clk : std_logic := '0'; signal rst : std_logic := '1';
  signal drive : signed(15 downto 0) := (others=>'0'); signal t1s : unsigned(4 downto 0) := (others=>'0');
  signal nsh : unsigned(3 downto 0) := to_unsigned(0,4); signal ms, ro : std_logic := '0';
  signal sn, cs, adc : signed(15 downto 0) := (others=>'0'); signal th : unsigned(15 downto 0); signal st : std_logic;
begin
  clk <= not clk after 5 ns;
  dut : entity work.qubit_sim port map(clk, rst, drive, to_unsigned(5120,16), t1s, nsh, to_signed(4096,16), ms, ro, sn, cs, adc, th, st);
  process procedure tick(n : natural) is begin for k in 1 to n loop wait until rising_edge(clk); end loop; end;
  begin
    wait for 22 ns; rst <= '0'; tick(3);
    drive <= to_signed(1000,16); tick(420); drive <= (others=>'0'); tick(2);       -- theta ~ pi
    ms <= '1'; tick(1); ms <= '0'; tick(2);
    assert st = '1' report "expected |1>" severity failure;
    t1s <= to_unsigned(4,5); tick(400);                                          -- T1 = 16 cycles
    assert th = 0 report "no T1 decay" severity failure;
    t1s <= (others=>'0'); ms <= '1'; tick(1); ms <= '0'; tick(2);
    assert st = '0' report "expected |0> after decay" severity failure;
       -- noiseless readout levels: cos=0, sin=32767 -> state0: +2047, state1: -2048
    -- (adc_out is 3 cycles after sin/cos, +1 for noise_shift/ro registers: wait 8 for margin)
    nsh <= to_unsigned(15,4); cs <= to_signed(0,16); sn <= to_signed(32767,16); ro <= '1'; tick(8);
    assert abs(to_integer(adc) - 2047) <= 2 report "adc0=" & integer'image(to_integer(adc)) severity failure;
    ro <= '0'; drive <= to_signed(1000,16); tick(420); drive <= (others=>'0'); tick(2);
    ms <= '1'; tick(1); ms <= '0'; ro <= '1'; tick(8);
    assert abs(to_integer(adc) + 2048) <= 2 report "adc1=" & integer'image(to_integer(adc)) severity failure;
    report "TB_PASS tb_qubit_sim"; finish;
  end process;
end;
