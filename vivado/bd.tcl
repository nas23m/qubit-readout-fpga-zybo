# Block design: Zynq PS7 (FCLK0 = 100 MHz) -> AXI interconnect -> qubit_core.  Sourced by build.tcl inside the project.
# BOARD_PART env var (Digilent board files installed) gives the correct DDR/MIO preset:
#   Zybo Z7-10 : digilent.com:zybo-z7-10:part0:1.0     Zybo (original): digilent.com:zybo:part0:1.0
create_bd_design qubit
set ps [create_bd_cell -type ip -vlnv xilinx.com:ip:processing_system7:5.5 ps7]
apply_bd_automation -rule xilinx.com:bd_rule:processing_system7 -config {make_external "FIXED_IO, DDR" apply_board_preset "1" Master "Disable" Slave "Disable"} $ps
set_property -dict [list CONFIG.PCW_USE_M_AXI_GP0 {1} CONFIG.PCW_FPGA0_PERIPHERAL_FREQMHZ {100}] $ps
set qc [create_bd_cell -type ip -vlnv user.org:user:qubit_core:1.0 qc]
apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config {Master "/ps7/M_AXI_GP0" Slave "/qc/s_axi" intc_ip "New AXI Interconnect" Clk_xbar "Auto" Clk_master "Auto" Clk_slave "Auto" ddr_seg "Auto" master_apm "0"} [get_bd_intf_pins qc/s_axi]
make_bd_pins_external [get_bd_pins qc/led]
assign_bd_address
validate_bd_design
save_bd_design
