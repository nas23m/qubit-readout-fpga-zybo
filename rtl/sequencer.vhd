-- Tiny deterministic CPU. Instr = op(8) | ch(8) | arg(48). Each non-WAIT instruction = 2 cycles
-- (fetch F0 + execute F1); WAIT n adds n cycles; ACQUIRE blocks until result valid.
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all; use work.qubit_pkg.all;
entity sequencer is port(clk, rst, start : in std_logic; instr : in std_logic_vector(63 downto 0);
  shots : in unsigned(15 downto 0); meas_valid, br_take : in std_logic; t_cnt : in unsigned(47 downto 0);
  pc : out unsigned(8 downto 0); play, acq_start, t_clear, done, br_cond, busy : out std_logic); end;
architecture rtl of sequencer is
  type st_t is (S_IDLE, S_F0, S_F1, S_WAIT, S_MEAS);
  signal st : st_t := S_IDLE; signal p : unsigned(8 downto 0) := (others=>'0');
  signal wcnt : unsigned(47 downto 0) := (others=>'0'); signal lcnt : unsigned(15 downto 0) := (others=>'0');
  signal op : std_logic_vector(7 downto 0); signal arg : unsigned(47 downto 0);
begin
  op <= instr(63 downto 56); arg <= unsigned(instr(47 downto 0));
  br_cond <= instr(48); pc <= p; busy <= '0' when st = S_IDLE else '1';
  process(clk) begin if rising_edge(clk) then
    play<='0'; acq_start<='0'; t_clear<='0'; done<='0';
    if rst='1' then st <= S_IDLE; p <= (others=>'0');
    else case st is
      when S_IDLE => if start='1' then p<=(others=>'0'); lcnt<=shots; t_clear<='1'; st<=S_F0; end if;
      when S_F0 => st <= S_F1;
      when S_F1 =>
        st <= S_F0; p <= p + 1;
        case op is
          when OP_PLAY   => play <= '1';
          when OP_WAIT   => wcnt <= arg; if arg /= 0 then st <= S_WAIT; end if;
          when OP_ACQ    => acq_start <= '1'; st <= S_MEAS;
          when OP_BRANCH => if br_take='1' then p <= arg(8 downto 0); end if;
          when OP_JUMP   => p <= arg(8 downto 0);
          when OP_SYNC   => if t_cnt < arg then st <= S_F1; p <= p; end if;
          when OP_LOOP   => if lcnt > 1 then lcnt <= lcnt - 1; p <= arg(8 downto 0); end if;
          when OP_HALT   => done <= '1'; st <= S_IDLE; p <= p;
          when others    => null;
        end case;
      when S_WAIT => wcnt <= wcnt - 1; if wcnt = 1 then st <= S_F0; end if;
      when S_MEAS => if meas_valid='1' then st <= S_F0; end if;
    end case; end if;
  end if; end process;
end;
