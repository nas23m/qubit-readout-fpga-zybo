-- Synchronous result FIFO (1024 x 65b). dout = mem(rp), registered (1-cycle latency). pop advances rp.
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all;
entity fifo_result is port(clk, rst, clr, wr_en, pop : in std_logic; din : in std_logic_vector(64 downto 0);
  dout : out std_logic_vector(64 downto 0); count : out unsigned(10 downto 0); full, empty : out std_logic); end;
architecture rtl of fifo_result is
  type m_t is array(0 to 1023) of std_logic_vector(64 downto 0); signal m : m_t;
  signal wp, rp : unsigned(10 downto 0) := (others=>'0'); signal cnt : unsigned(10 downto 0);
begin
  cnt <= wp - rp; count <= cnt; full <= '1' when cnt = 1024 else '0'; empty <= '1' when cnt = 0 else '0';
  process(clk) begin if rising_edge(clk) then
    if rst='1' or clr='1' then wp<=(others=>'0'); rp<=(others=>'0');
    else
      if wr_en='1' and cnt /= 1024 then m(to_integer(wp(9 downto 0))) <= din; wp <= wp + 1; end if;
      if pop='1' and cnt /= 0 then rp <= rp + 1; end if;
    end if;
    dout <= m(to_integer(rp(9 downto 0)));
  end if; end process;
end;
