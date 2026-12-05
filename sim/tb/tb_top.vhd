-- Closed-loop system test through the AXI4-Lite port (same path the ARM/Python uses)
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all; use std.env.all;
entity tb_top is end;
architecture sim of tb_top is
  signal clk : std_logic := '0'; signal rstn : std_logic := '0';
  signal awaddr, araddr : std_logic_vector(7 downto 0) := (others=>'0'); signal awvalid, wvalid, arvalid, bready, rready : std_logic := '0';
  signal awready, wready, bvalid, arready, rvalid : std_logic; signal wdata, rdata : std_logic_vector(31 downto 0) := (others=>'0');
  signal bresp, rresp : std_logic_vector(1 downto 0); signal led : std_logic_vector(3 downto 0);
  constant R_CTRL : natural := 16#00#; constant R_STATUS : natural := 16#04#; constant R_AMP : natural := 16#0C#;
  constant R_PLEN : natural := 16#10#; constant R_SHOTS : natural := 16#24#; constant R_CNT : natural := 16#28#;
  constant R_I : natural := 16#2C#; constant R_Q : natural := 16#30#; constant R_BIT : natural := 16#34#; constant R_POP : natural := 16#38#;
  constant R_T1 : natural := 16#3C#; constant R_IA : natural := 16#4C#; constant R_ILO : natural := 16#50#; constant R_IHI : natural := 16#54#;
  constant R_EA : natural := 16#58#; constant R_ED : natural := 16#5C#; constant R_VER : natural := 16#60#;
begin
  clk <= not clk after 5 ns;
  dut : entity work.top port map(clk, rstn, awaddr, awvalid, awready, wdata, "1111", wvalid, wready, bresp, bvalid, bready,
      araddr, arvalid, arready, rdata, rresp, rvalid, rready, led);
  process
    variable v : std_logic_vector(31 downto 0); variable q : integer; variable b : integer;
    procedure wr(a : natural; d : natural) is begin
      awaddr <= std_logic_vector(to_unsigned(a,8)); wdata <= std_logic_vector(to_unsigned(d,32)); awvalid <= '1'; wvalid <= '1';
      loop wait until rising_edge(clk); exit when awready='1' and wready='1'; end loop;
      awvalid <= '0'; wvalid <= '0'; bready <= '1';
      loop wait until rising_edge(clk); exit when bvalid='1'; end loop; bready <= '0'; end;
    procedure wrv(a : natural; d : std_logic_vector(31 downto 0)) is begin
      awaddr <= std_logic_vector(to_unsigned(a,8)); wdata <= d; awvalid <= '1'; wvalid <= '1';
      loop wait until rising_edge(clk); exit when awready='1' and wready='1'; end loop;
      awvalid <= '0'; wvalid <= '0'; bready <= '1';
      loop wait until rising_edge(clk); exit when bvalid='1'; end loop; bready <= '0'; end;
    procedure rd(a : natural; d : out std_logic_vector(31 downto 0)) is begin
      araddr <= std_logic_vector(to_unsigned(a,8)); arvalid <= '1';
      loop wait until rising_edge(clk); exit when arready='1'; end loop;
      arvalid <= '0'; rready <= '1';
      loop wait until rising_edge(clk); exit when rvalid='1'; end loop; d := rdata; rready <= '0'; end;
    procedure ins(a : natural; op : natural; ch : natural; arg : natural) is begin
      wr(R_IA, a); wr(R_ILO, arg); wrv(R_IHI, std_logic_vector(to_unsigned(op,8)) & std_logic_vector(to_unsigned(ch,8)) & x"0000"); end;   -- op<<24 in hi word
    procedure run is variable s : std_logic_vector(31 downto 0); begin
      wr(R_CTRL, 1);
      for k in 0 to 4000 loop rd(R_STATUS, s); exit when s(1)='1'; end loop;
      assert s(1)='1' report "program never finished" severity failure; end;
    procedure check_all(n : natural; exp_bit : natural) is variable s : std_logic_vector(31 downto 0); begin
      rd(R_CNT, s); assert to_integer(unsigned(s)) = n report "result count " & integer'image(to_integer(unsigned(s))) severity failure;
      for k in 1 to n loop
        rd(R_BIT, s); b := to_integer(unsigned(s)); rd(R_Q, s); q := to_integer(signed(s));
        assert b = exp_bit report "bit mismatch, shot " & integer'image(k) & " Q=" & integer'image(q) severity failure;
        if exp_bit = 1 then assert q > 0 report "Q should be >0" severity failure; else assert q < 0 report "Q should be <0" severity failure; end if;
        wr(R_POP, 1); end loop; end;
  begin
    wait for 50 ns; rstn <= '1'; wait for 50 ns;
    rd(R_VER, v); assert v = x"51420001" report "bad version" severity failure;
    wr(R_EA, 0); for k in 0 to 63 loop wr(R_ED, 32767); end loop;     -- square envelope, auto-increment
    wr(R_PLEN, 64); wr(R_T1, 0);
    -- A: ground state, 20 shots, amp 0 -> all 0
    ins(0, 1, 0, 0); ins(1, 2, 0, 68); ins(2, 3, 0, 0); ins(3, 7, 0, 0); ins(4, 255, 0, 0);
    wr(R_AMP, 0); wr(R_SHOTS, 20); run; check_all(20, 0);
    report "A ok: ground state reads 0";
    -- B: pi pulse (amp 3277, square 64) -> 1
    wr(R_AMP, 3277); wr(R_SHOTS, 1); run; check_all(1, 1);
    report "B ok: pi pulse reads 1";
    -- C: qubit now |1>; T1 = 8 cycles, wait 300, measure -> 0
    wr(R_T1, 3); ins(0, 2, 0, 300); ins(1, 3, 0, 0); ins(2, 255, 0, 0); run; check_all(1, 0);
    report "C ok: T1 decay reads 0";
    report "TB_PASS tb_top"; finish;
  end process;
end;
