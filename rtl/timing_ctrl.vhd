-- Global cycle counter: cleared at program start, runs while busy (deterministic timestamps)
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all;
entity timing_ctrl is port(clk, rst, clear, run : in std_logic; t_cnt : out unsigned(47 downto 0)); end;
architecture rtl of timing_ctrl is signal t : unsigned(47 downto 0) := (others=>'0'); begin
  process(clk) begin if rising_edge(clk) then
    if rst='1' or clear='1' then t <= (others=>'0'); elsif run='1' then t <= t + 1; end if;
  end if; end process; t_cnt <= t;
end;
