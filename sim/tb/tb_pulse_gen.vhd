library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all; use std.env.all;
entity tb_pulse_gen is end;
architecture sim of tb_pulse_gen is
  signal clk : std_logic := '0'; signal rst : std_logic := '1'; signal start, we, busy : std_logic := '0';
  signal waddr, raddr : unsigned(9 downto 0) := (others=>'0'); signal din, dout, env_amp, i_o, q_o : signed(15 downto 0) := (others=>'0');
begin
  clk <= not clk after 5 ns;
  mem : entity work.envelope_mem port map(clk, we, waddr, raddr, din, dout);
  dut : entity work.pulse_gen port map(clk, rst, start, to_unsigned(8,10), to_signed(16384,16), dout,
          to_signed(0,16), to_signed(32767,16), raddr, env_amp, i_o, q_o, busy);
  process variable idx : integer := 0; variable maxb : integer := 0; begin
    wait for 22 ns; rst <= '0';
    for k in 0 to 7 loop
      wait until rising_edge(clk); we <= '1'; waddr <= to_unsigned(k,10); din <= to_signed((k+1)*1000,16);
    end loop;
    wait until rising_edge(clk); we <= '0';
    wait until rising_edge(clk); start <= '1'; wait until rising_edge(clk); start <= '0';
    for k in 0 to 39 loop
      wait until rising_edge(clk);
      if env_amp /= 0 then
        assert to_integer(env_amp) = (idx+1)*500 report "env_amp mismatch at " & integer'image(idx) severity failure;
        idx := idx + 1; end if;
    end loop;
    assert idx = 8 report "expected 8 samples, got " & integer'image(idx) severity failure;
    assert busy = '0' report "busy stuck" severity failure;
    report "TB_PASS tb_pulse_gen"; finish;
  end process;
end;
