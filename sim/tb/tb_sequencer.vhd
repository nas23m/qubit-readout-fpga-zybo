-- PLAY/WAIT spacing must be exactly N+4 cycles; LOOP x3 gives 3 plays
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all; use std.env.all;
entity tb_sequencer is end;
architecture sim of tb_sequencer is
  signal clk : std_logic := '0'; signal rst : std_logic := '1';
  signal start, we, play, acq, tclr, done, bcond, busy : std_logic := '0';
  signal waddr, pc : unsigned(8 downto 0) := (others=>'0'); signal din, ins : std_logic_vector(63 downto 0) := (others=>'0');
  signal shots : unsigned(15 downto 0) := to_unsigned(1,16); signal t : unsigned(47 downto 0) := (others=>'0');
  signal cyc : integer := 0; signal nplay : integer := 0; signal t_last : integer := -1; signal spacing : integer := 0;
  function mk(op : std_logic_vector(7 downto 0); a : natural) return std_logic_vector is begin
    return op & x"00" & std_logic_vector(to_unsigned(a,48)); end;
begin
  clk <= not clk after 5 ns;
  mem : entity work.instr_mem port map(clk=>clk, we=>we, waddr=>waddr, raddr=>pc, din=>din, dout=>ins);
  dut : entity work.sequencer port map(clk, rst, start, ins, shots, '0', '0', t, pc, play, acq, tclr, done, bcond, busy);
  process(clk) begin if rising_edge(clk) then cyc <= cyc + 1;
    if play='1' then nplay <= nplay + 1; if t_last >= 0 then spacing <= cyc - t_last; end if; t_last <= cyc; end if; end if; end process;
  process
    procedure wr(a : natural; w : std_logic_vector(63 downto 0)) is begin
      wait until rising_edge(clk); we <= '1'; waddr <= to_unsigned(a,9); din <= w; wait until rising_edge(clk); we <= '0'; end;
  variable n0 : integer;
  begin
    wait for 22 ns; rst <= '0';
    wr(0, mk(x"01",0)); wr(1, mk(x"02",10)); wr(2, mk(x"01",0)); wr(3, mk(x"FF",0));
    wait until rising_edge(clk); start <= '1'; wait until rising_edge(clk); start <= '0';
    wait until done = '1'; wait for 10 ns;
    assert nplay = 2 report "plays=" & integer'image(nplay) severity failure;
    assert spacing = 14 report "spacing=" & integer'image(spacing) & " expected 14" severity failure;
    -- LOOP test
    n0 := nplay; shots <= to_unsigned(3,16);
    wr(0, mk(x"01",0)); wr(1, mk(x"07",0)); wr(2, mk(x"FF",0));
    wait until rising_edge(clk); start <= '1'; wait until rising_edge(clk); start <= '0';
    wait until done = '1'; wait for 10 ns;
    assert nplay - n0 = 3 report "loop plays=" & integer'image(nplay) severity failure;
    report "TB_PASS tb_sequencer"; finish;
  end process;
end;
