# JTAG-program the PL (USB cable). Linux/PYNQ normally loads the .bit itself via Overlay(); use this for bare-metal tests.
open_hw_manager; connect_hw_server; open_hw_target
set dev [lindex [get_hw_devices xc7z*] 0]
set_property PROGRAM.FILE [file normalize sw/overlay/qubit.bit] $dev
program_hw_devices $dev
