-- NCO -> sample = 8000*cos -> demod. Mean(I) must be ~0.5*8000*32767, mean(Q) ~ 0
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all; use std.env.all;
entity tb_demod is end;
architecture sim of tb_demod is
  signal clk : std_logic := '0'; signal rst : std_logic := '1';
  signal s, c, cd, sd, smp : signed(15 downto 0) := (others=>'0'); signal ib, qb : signed(31 downto 0);
begin
  clk <= not clk after 5 ns;
  nco : entity work.nco_dds port map(clk, rst, '0', x"1999999A", (others=>'0'), s, c);
  dm  : entity work.demod port map(clk, smp, cd, sd, ib, qb);
  process(clk) begin if rising_edge(clk) then
    smp <= resize(shift_right(c*to_signed(8000,16), 15), 16); cd <= c; sd <= s; end if; end process;
  process variable ai, aq : integer := 0; begin
    wait for 22 ns; rst <= '0'; for k in 0 to 20 loop wait until rising_edge(clk); end loop;
    for k in 0 to 999 loop wait until rising_edge(clk); ai := ai + to_integer(ib)/1000; aq := aq + to_integer(qb)/1000; end loop;
    report "mean I=" & integer'image(ai) & " Q=" & integer'image(aq);
    assert abs(ai - 131068000) < 4000000 report "I mean wrong" severity failure;
    assert abs(aq) < 4000000 report "Q mean wrong" severity failure;
    report "TB_PASS tb_demod"; finish;
  end process;
end;
