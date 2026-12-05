-- On start: reads `len` envelope samples, scales by amp, modulates carrier -> I/Q.
-- env_amp (baseband shaped amplitude) is what the digital-twin qubit "sees".
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all;
entity pulse_gen is port(clk, rst, start : in std_logic; len : in unsigned(9 downto 0);
  amp, env_in, sin_i, cos_i : in signed(15 downto 0); env_addr : out unsigned(9 downto 0);
  env_amp, i_out, q_out : out signed(15 downto 0); busy : out std_logic); end;
architecture rtl of pulse_gen is
  signal a : unsigned(9 downto 0) := (others=>'0'); signal cnt : unsigned(10 downto 0) := (others=>'0');
  signal r0, r1, r2, r3 : std_logic := '0'; signal ea : signed(15 downto 0) := (others=>'0');
begin
  process(clk) begin if rising_edge(clk) then
    if rst='1' then r0<='0'; r1<='0'; r2<='0'; r3<='0'; a<=(others=>'0'); cnt<=(others=>'0');
    else
      r1 <= r0; r2 <= r1; r3 <= r2;
      if start='1' then r0<='1'; a<=(others=>'0'); cnt<=(others=>'0');
      elsif r0='1' then
        a <= a + 1; cnt <= cnt + 1;
        if cnt + 1 >= resize(len, 11) then r0 <= '0'; end if;
      end if;
      if r1='1' then ea <= resize(shift_right(env_in*amp, 15), 16); else ea <= (others=>'0'); end if;
      i_out <= resize(shift_right(ea*cos_i, 15), 16);
      q_out <= resize(shift_right(ea*sin_i, 15), 16);
    end if;
  end if; end process;
  env_addr <= a; env_amp <= ea; busy <= r0 or r1 or r2 or r3;
end;
