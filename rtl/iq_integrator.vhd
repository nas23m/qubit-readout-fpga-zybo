-- Sums n_samples valid I/Q samples after `start`; pulses done with i_sum/q_sum latched
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all;
entity iq_integrator is port(clk, rst, start : in std_logic; i, q : in signed(31 downto 0); valid : in std_logic;
  n_samples : in unsigned(15 downto 0); i_sum, q_sum : out signed(47 downto 0) := (others=>'0'); done : out std_logic); end;
architecture rtl of iq_integrator is
  signal ai, aq : signed(47 downto 0) := (others=>'0'); signal n : unsigned(15 downto 0) := (others=>'0');
  signal act : std_logic := '0'; begin
  process(clk) begin if rising_edge(clk) then
    done <= '0';
    if rst='1' then act<='0';
    elsif start='1' then act<='1'; ai<=(others=>'0'); aq<=(others=>'0'); n<=(others=>'0');
    elsif act='1' and valid='1' then
      ai <= ai + resize(i,48); aq <= aq + resize(q,48); n <= n + 1;
      if n + 1 >= n_samples then
        act <= '0'; done <= '1'; i_sum <= ai + resize(i,48); q_sum <= aq + resize(q,48); end if;
    end if;
  end if; end process;
end;
