# Test plan
| Level | Test | Pass criterion | Command |
|---|---|---|---|
| Unit | tb_nco_dds + check_nco.py | NCO == NumPy model, <=1 LSB | make sim |
| Unit | tb_pulse_gen | 8 samples = env*amp>>15, busy drops | make sim |
| Unit | tb_demod | mean I = 0.5*A*32767 (+-3%), mean Q ~ 0 | make sim |
| Unit | tb_integrator | sum of 10 samples exact | make sim |
| Unit | tb_sequencer | PLAY-WAIT n-PLAY spacing = n+4 cycles, LOOP x3 | make sim |
| Unit | tb_qubit_sim | drive->|1>, T1 decay->|0>, readout levels | make sim |
| System | tb_top (via AXI) | ground reads 0 x20, pi pulse reads 1, T1 wait reads 0, Q sign matches | make sim |
| System | cocotb test_rabi | P1(0)<0.1, P1(pi)>0.75, P1(pi/2) in 0.25..0.75, P1(2pi)<0.3 | make cocotb |
| System | cocotb test_t1 | P1 decays with T1=512 cycles | make cocotb |
| System | cocotb test_readout | F0>0.95, F1>0.80, blobs separated >4 sigma | make cocotb |
| System | cocotb test_active_reset | P1 after feedback < 0.15 | make cocotb |
| Software | pytest sw/tests | Rabi pi-amp within 8%, fidelity>0.95, T1 fit, active reset | make sw-test |
| Board | notebooks 01-04 with backend pynq/mmap | same plots as emulator (statistically) | Jupyter on Zybo |
