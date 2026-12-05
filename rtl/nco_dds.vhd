-- Phase-accumulator oscillator. f_out = freq_word/2^32 * f_clk. sync restarts phase (coherent runs).
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all; use work.qubit_pkg.all;
entity nco_dds is port(clk, rst, sync : in std_logic; freq_word : in unsigned(31 downto 0);
  phase_off : in unsigned(9 downto 0); sin_o, cos_o : out signed(15 downto 0)); end;
architecture rtl of nco_dds is signal acc : unsigned(31 downto 0) := (others=>'0'); begin
  process(clk) variable idx : unsigned(9 downto 0); begin if rising_edge(clk) then
    if rst='1' or sync='1' then acc <= (others=>'0'); else acc <= acc + freq_word; end if;
    idx := acc(31 downto 22) + phase_off;
    sin_o <= SIN_LUT(to_integer(idx));
    cos_o <= SIN_LUT(to_integer(idx + 256));
  end if; end process;
end;
