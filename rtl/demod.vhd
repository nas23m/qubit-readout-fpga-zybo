-- Digital down-conversion: sample x cos / -sample x sin -> baseband I/Q (32 bit)
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all;
entity demod is port(clk : in std_logic; sample, ref_cos, ref_sin : in signed(15 downto 0);
  i_bb, q_bb : out signed(31 downto 0)); end;
architecture rtl of demod is begin
  process(clk) begin if rising_edge(clk) then
    i_bb <= sample*ref_cos; q_bb <= -(sample*ref_sin); end if; end process;
end;
