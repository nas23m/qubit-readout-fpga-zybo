library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all; use std.env.all;
entity tb_integrator is end;
architecture sim of tb_integrator is
  signal clk : std_logic := '0'; signal rst : std_logic := '1'; signal start, done : std_logic := '0';
  signal isum, qsum : signed(47 downto 0);
begin
  clk <= not clk after 5 ns;
  dut : entity work.iq_integrator port map(clk, rst, start, to_signed(100,32), to_signed(-50,32), '1', to_unsigned(10,16), isum, qsum, done);
  process begin
    wait for 22 ns; rst <= '0'; wait until rising_edge(clk); start <= '1'; wait until rising_edge(clk); start <= '0';
    for k in 0 to 30 loop wait until rising_edge(clk); exit when done='1'; end loop;
    assert done = '1' report "no done" severity failure;
    assert isum = 1000 and qsum = -500 report "sum wrong " & integer'image(to_integer(isum)) severity failure;
    report "TB_PASS tb_integrator"; finish;
  end process;
end;
