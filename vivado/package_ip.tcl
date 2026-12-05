# Package rtl/ as IP "qubit_core" -> build/ip_repo.  Run via vivado/build.tcl (or: vivado -mode batch -source vivado/package_ip.tcl)
set root [file normalize [file dirname [info script]]/..]
set files {}; set fh [open $root/scripts/files.txt]
foreach l [split [read $fh] "\n"] { if {$l ne ""} { lappend files $root/$l } }; close $fh
create_project -force pkg $root/build/pkg -part xc7z010clg400-1
add_files $files
set_property file_type {VHDL 2008} [get_files *.vhd]
set_property top top [current_fileset]
update_compile_order -fileset sources_1
ipx::package_project -root_dir $root/build/ip_repo/qubit_core -vendor user.org -library user -taxonomy /UserIP -import_files -force
set core [ipx::current_core]
set_property name qubit_core $core; set_property version 1.0 $core
ipx::infer_bus_interfaces xilinx.com:interface:aximm_rtl:1.0 $core
ipx::associate_bus_interfaces -busif s_axi -clock s_axi_aclk $core
ipx::create_xgui_files $core; ipx::update_checksums $core; ipx::save_core $core
close_project
