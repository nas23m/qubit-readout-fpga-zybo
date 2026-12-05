-- Boxcar low-pass FIR (all-ones taps) + decimate by 2**LOG2R (integrate-and-dump)
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all;
entity fir_decimator is generic(LOG2R : natural := 2);
  port(clk, rst : in std_logic; din : in signed(31 downto 0); din_valid : in std_logic;
       dout : out signed(31 downto 0); dout_valid : out std_logic); end;
architecture rtl of fir_decimator is
  signal acc : signed(33 downto 0) := (others=>'0'); signal cnt : unsigned(LOG2R-1 downto 0) := (others=>'0'); begin
  process(clk) variable s : signed(33 downto 0); begin if rising_edge(clk) then
    dout_valid <= '0';
    if rst='1' then acc<=(others=>'0'); cnt<=(others=>'0');
    elsif din_valid='1' then
      s := acc + resize(din, 34);
      if cnt = to_unsigned(2**LOG2R - 1, LOG2R) then
        dout <= resize(shift_right(s, LOG2R), 32); dout_valid <= '1'; acc<=(others=>'0'); cnt<=(others=>'0');
      else acc <= s; cnt <= cnt + 1; end if;
    end if;
  end if; end process;
end;
