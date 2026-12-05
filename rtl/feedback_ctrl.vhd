-- Holds last measured bit; br_take = (last_bit == branch condition) for BRANCH (active reset)
library ieee; use ieee.std_logic_1164.all;
entity feedback_ctrl is port(clk, rst, clear, meas_valid, meas_bit, br_cond : in std_logic;
  last_bit, br_take : out std_logic); end;
architecture rtl of feedback_ctrl is signal lb : std_logic := '0'; begin
  process(clk) begin if rising_edge(clk) then
    if rst='1' or clear='1' then lb <= '0'; elsif meas_valid='1' then lb <= meas_bit; end if;
  end if; end process;
  last_bit <= lb; br_take <= '1' when lb = br_cond else '0';
end;
