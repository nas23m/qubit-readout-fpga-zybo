-- Program BRAM, 512 x 64 bit, synchronous read. Unwritten words = NOP.
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all;
entity instr_mem is port(clk, we : in std_logic; waddr, raddr : in unsigned(8 downto 0);
  din : in std_logic_vector(63 downto 0); dout : out std_logic_vector(63 downto 0)); end;
architecture rtl of instr_mem is
  type m_t is array(0 to 511) of std_logic_vector(63 downto 0);
  signal m : m_t := (others=>(others=>'0'));
begin
  process(clk) begin if rising_edge(clk) then
    if we='1' then m(to_integer(waddr)) <= din; end if;
    dout <= m(to_integer(raddr)); end if; end process;
end;
