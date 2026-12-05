-- Pulse-shape BRAM, 1024 x s16, synchronous read (1 cycle latency)
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all;
entity envelope_mem is port(clk, we : in std_logic; waddr, raddr : in unsigned(9 downto 0);
  din : in signed(15 downto 0); dout : out signed(15 downto 0)); end;
architecture rtl of envelope_mem is
  type m_t is array(0 to 1023) of signed(15 downto 0);
  signal m : m_t := (others=>(others=>'0'));
begin
  process(clk) begin if rising_edge(clk) then
    if we='1' then m(to_integer(waddr)) <= din; end if;
    dout <= m(to_integer(raddr)); end if; end process;
end;
