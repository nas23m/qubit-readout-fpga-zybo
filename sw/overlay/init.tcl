connect
source sw/overlay/ps7_init.tcl
targets -set -nocase -filter {name =~ "arm*#0"}
rst -processor
ps7_init
targets -set -filter {name =~ "xc7z*"}
fpga -file sw/overlay/qubit.bit
targets -set -nocase -filter {name =~ "arm*#0"}
ps7_post_config