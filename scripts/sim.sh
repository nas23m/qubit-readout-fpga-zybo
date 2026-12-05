#!/usr/bin/env bash
# Run all VHDL testbenches with GHDL (mcode or llvm).  usage: scripts/sim.sh [tb_name ...]
set -e; cd "$(dirname "$0")/.."; mkdir -p build; cd build
G=${GHDL:-ghdl}; F="--std=08 -frelaxed"
$G -a $F $(sed 's#^#../#' ../scripts/files.txt) ../sim/tb/tb_*.vhd 2>&1 | grep -v -i warning || true
TBS=${@:-tb_nco_dds tb_pulse_gen tb_demod tb_integrator tb_sequencer tb_qubit_sim tb_top}
for t in $TBS; do
  out=$($G --elab-run $F $t --stop-time=50ms 2>&1) || { echo "$out" | tail -5; echo "FAIL $t"; exit 1; }
  echo "$out" | grep -q TB_PASS && echo "PASS $t" || { echo "$out" | tail -5; echo "FAIL $t"; exit 1; }
done
python3 ../sim/golden/check_nco.py nco_out.txt
