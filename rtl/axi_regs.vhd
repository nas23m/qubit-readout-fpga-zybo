-- AXI4-Lite slave -> simple register bus (word addresses). One outstanding transaction at a time.
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all;
entity axi_regs is port(
  aclk, aresetn : in std_logic;
  awaddr : in std_logic_vector(7 downto 0); awvalid : in std_logic; awready : out std_logic;
  wdata : in std_logic_vector(31 downto 0); wstrb : in std_logic_vector(3 downto 0); wvalid : in std_logic; wready : out std_logic;
  bresp : out std_logic_vector(1 downto 0); bvalid : out std_logic; bready : in std_logic;
  araddr : in std_logic_vector(7 downto 0); arvalid : in std_logic; arready : out std_logic;
  rdata : out std_logic_vector(31 downto 0); rresp : out std_logic_vector(1 downto 0); rvalid : out std_logic; rready : in std_logic;
  reg_waddr, reg_raddr : out unsigned(5 downto 0); reg_wdata : out std_logic_vector(31 downto 0);
  reg_we : out std_logic; reg_rdata : in std_logic_vector(31 downto 0)); end;
architecture rtl of axi_regs is
  type ws_t is (W_IDLE, W_ACC, W_RESP); type rs_t is (R_IDLE, R_ACC, R_RESP);
  signal ws : ws_t := W_IDLE; signal rs : rs_t := R_IDLE;
  signal bv, rv : std_logic := '0';
begin
  bresp <= "00"; rresp <= "00"; bvalid <= bv; rvalid <= rv;
  process(aclk) begin if rising_edge(aclk) then
    awready <= '0'; wready <= '0'; arready <= '0'; reg_we <= '0';
    if aresetn='0' then ws <= W_IDLE; rs <= R_IDLE; bv <= '0'; rv <= '0';
    else
      case ws is
        when W_IDLE => if awvalid='1' and wvalid='1' then
            reg_waddr <= unsigned(awaddr(7 downto 2)); reg_wdata <= wdata; awready <= '1'; wready <= '1'; ws <= W_ACC; end if;
        when W_ACC  => reg_we <= '1'; bv <= '1'; ws <= W_RESP;
        when W_RESP => if bready='1' then bv <= '0'; ws <= W_IDLE; end if;
      end case;
      case rs is
        when R_IDLE => if arvalid='1' then reg_raddr <= unsigned(araddr(7 downto 2)); arready <= '1'; rs <= R_ACC; end if;
        when R_ACC  => rdata <= reg_rdata; rv <= '1'; rs <= R_RESP;
        when R_RESP => if rready='1' then rv <= '0'; rs <= R_IDLE; end if;
      end case;
    end if;
  end if; end process;
end;
