#!/usr/bin/env bash
# Copy bitstream + software to the Zybo over Ethernet. usage: scripts/deploy.sh [user@host]   (default xilinx@pynq)
T=${1:-xilinx@pynq}; cd "$(dirname "$0")/.."
ssh $T "mkdir -p ~/qubit_zybo"; scp -r sw $T:~/qubit_zybo/
echo "On the board:  cd ~/qubit_zybo && sudo python3 -c \"from sw.drivers.fpga_if import FPGA; f=FPGA('pynq', bit='sw/overlay/qubit.bit'); print('OK')\""
