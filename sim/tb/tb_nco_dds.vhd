-- Dumps NCO output to nco_out.txt; sim/golden/check_nco.py compares it with NumPy
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all; use std.textio.all; use std.env.all;
entity tb_nco_dds is end;
architecture sim of tb_nco_dds is
  signal clk : std_logic := '0'; signal rst : std_logic := '1'; signal s, c : signed(15 downto 0);
  file f : text open write_mode is "nco_out.txt";
begin
  clk <= not clk after 5 ns;
  dut : entity work.nco_dds port map(clk, rst, '0', x"1999999A", (others=>'0'), s, c);
  process variable l : line; begin
    wait for 22 ns; rst <= '0';
    for k in 0 to 1999 loop
      wait until rising_edge(clk);
      write(l, to_integer(s)); write(l, string'(" ")); write(l, to_integer(c)); writeline(f, l);
    end loop;
    report "TB_PASS tb_nco_dds (run sim/golden/check_nco.py)"; finish;
  end process;
end;
