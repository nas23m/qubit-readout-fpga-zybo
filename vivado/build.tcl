# Full flow:  vivado -mode batch -source vivado/build.tcl       (env BOARD_PART optional but recommended)
set root [file normalize [file dirname [info script]]/..]
source $root/vivado/package_ip.tcl
create_project -force qubit $root/build/vivado -part xc7z010clg400-1
set_property target_language VHDL [current_project]
if {[info exists ::env(BOARD_PART)]} { set_property board_part $::env(BOARD_PART) [current_project] }
set_property ip_repo_paths $root/build/ip_repo [current_project]; update_ip_catalog
source $root/vivado/bd.tcl
add_files -fileset constrs_1 [list $root/constraints/zybo.xdc $root/constraints/timing.xdc]
make_wrapper -files [get_files qubit.bd] -top; add_files -norecurse [glob $root/build/vivado/qubit.gen/sources_1/bd/qubit/hdl/qubit_wrapper.vhd]
set_property top qubit_wrapper [current_fileset]
launch_runs impl_1 -to_step write_bitstream -jobs 4; wait_on_run impl_1
file mkdir $root/sw/overlay
file copy -force [glob $root/build/vivado/qubit.runs/impl_1/*.bit] $root/sw/overlay/qubit.bit
file copy -force [glob $root/build/vivado/qubit.gen/sources_1/bd/qubit/hw_handoff/qubit.hwh] $root/sw/overlay/qubit.hwh
puts "DONE: sw/overlay/qubit.bit + qubit.hwh"
