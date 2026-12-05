-- Projects (I,Q) on a rotated axis and compares with thr -> qubit bit. 3-cycle pipeline.
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all;
entity discriminator is port(clk, rst, start : in std_logic; i_sum, q_sum : in signed(47 downto 0);
  rot_cos, rot_sin : in signed(15 downto 0); thr : in signed(31 downto 0);
  valid, state : out std_logic; i_out, q_out : out signed(31 downto 0)); end;
architecture rtl of discriminator is
  signal v1, v2 : std_logic := '0'; signal i32, q32 : signed(31 downto 0) := (others=>'0');
  signal p : signed(49 downto 0) := (others=>'0'); begin
  process(clk) begin if rising_edge(clk) then
    v1 <= start; i32 <= i_sum(47 downto 16); q32 <= q_sum(47 downto 16);
    v2 <= v1; p <= resize(i32*rot_cos, 50) + resize(q32*rot_sin, 50);
    valid <= v2; i_out <= i32; q_out <= q32;
    if resize(shift_right(p, 15), 32) > thr then state <= '1'; else state <= '0'; end if;
  end if; end process;
end;
