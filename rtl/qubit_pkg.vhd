-- Shared constants: sine LUT (1024 x s16) and sequencer opcodes
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all; use ieee.math_real.all;
package qubit_pkg is
  type lut_t is array(0 to 1023) of signed(15 downto 0);
  function make_sin return lut_t;
  constant SIN_LUT : lut_t := make_sin;
  constant OP_NOP    : std_logic_vector(7 downto 0) := x"00";
  constant OP_PLAY   : std_logic_vector(7 downto 0) := x"01";
  constant OP_WAIT   : std_logic_vector(7 downto 0) := x"02";
  constant OP_ACQ    : std_logic_vector(7 downto 0) := x"03";
  constant OP_BRANCH : std_logic_vector(7 downto 0) := x"04";
  constant OP_JUMP   : std_logic_vector(7 downto 0) := x"05";
  constant OP_SYNC   : std_logic_vector(7 downto 0) := x"06";
  constant OP_LOOP   : std_logic_vector(7 downto 0) := x"07";
  constant OP_HALT   : std_logic_vector(7 downto 0) := x"FF";
end package;
package body qubit_pkg is
  function make_sin return lut_t is variable t : lut_t; begin
    for i in 0 to 1023 loop
      t(i) := to_signed(integer(round(32767.0*sin(2.0*MATH_PI*real(i)/1024.0))),16);
    end loop; return t; end function;
end package body;
