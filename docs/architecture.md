# Architecture
```
 AXI4-Lite (PS ARM / Python)                       100 MHz single clock (PS FCLK0)
        |
   axi_regs -> register file (top.vhd) --------------------------------+
        |                                                              |
 instr_mem -> sequencer --play--> pulse_gen <- envelope_mem            |
   (program)   |   |    |           | env_amp (+ I/Q at 10 MHz carrier) |
               |   |    |           v                                   |
               |   |    +--acq--> qubit_sim  (DIGITAL TWIN: Rabi, T1, collapse, resonator IQ + noise)
               |   |                |  adc sample                       |
               |   +--br_take--feedback_ctrl <--- bit ---+             |
               |                    demod -> fir_decimator(/4) -> iq_integrator -> discriminator -> fifo_result
          timing_ctrl (global cycle counter, SYNC)                    results -> RES_* registers
```
* Real parts (what you would keep on a real setup): sequencer/ISA, pulse generation, NCO, demod, FIR, integrator, discriminator, feedback, register interface, host software.
* Replaced by the twin: DAC, qubit, resonator, ADC (qubit_sim.vhd). Rotating-frame toy model: the qubit sees the pulse *envelope*; readout tone is the NCO carrier phase-shifted by the qubit state.
* Timing: 2 cycles per instruction, WAIT n adds n cycles, ACQUIRE blocks until the discriminator result (~win_len+10 cycles), feedback branch adds 2 cycles after result.
