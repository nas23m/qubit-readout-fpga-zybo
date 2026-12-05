-- 32-bit Galois LFSR advanced 32 steps per clock (uncorrelated words)
library ieee; use ieee.std_logic_1164.all;
entity lfsr is generic(SEED : std_logic_vector(31 downto 0) := x"1ACE1ACE");
  port(clk, rst : in std_logic; q : out std_logic_vector(31 downto 0)); end;
architecture rtl of lfsr is
  signal s : std_logic_vector(31 downto 0) := SEED;
  function step(x : std_logic_vector(31 downto 0)) return std_logic_vector is
    variable v : std_logic_vector(31 downto 0) := x; begin
    for i in 1 to 32 loop
      if v(0)='1' then v := ('0' & v(31 downto 1)) xor x"80200003";
      else v := '0' & v(31 downto 1); end if;
    end loop; return v; end function;
begin
  process(clk) begin if rising_edge(clk) then
    if rst='1' then s <= SEED; else s <= step(s); end if; end if; end process;
  q <= s;
end;
