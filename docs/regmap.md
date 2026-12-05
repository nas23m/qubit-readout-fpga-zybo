# Register map (AXI4-Lite, base 0x43C00000 by default; byte offsets)
| Off | Name | Dir | Meaning |
|---|---|---|---|
| 00 | CTRL | W | b0 start program, b1 clear result FIFO |
| 04 | STATUS | R | b0 busy, b1 done (sticky until next start), b2 fifo full, b3 last measured bit |
| 08 | FREQ | RW | NCO word, f = word/2^32 x 100 MHz (default 0x1999999A = 10 MHz) |
| 0C | AMP | RW | signed 16-bit pulse amplitude (32767 = full scale) |
| 10 | PULSE_LEN | RW | envelope samples played per PLAY (<=1023) |
| 14 | WIN_LEN | RW | readout window, cycles (multiple of 4) |
| 18 | THR | RW | signed 32-bit discrimination threshold |
| 1C/20 | ROT_COS / ROT_SIN | RW | signed 16-bit projection axis (default 0 / 32767 = Q axis) |
| 24 | SHOTS | RW | repeat count used by LOOP |
| 28 | RES_COUNT | R | results waiting in FIFO (max 1024) |
| 2C/30/34 | RES_I / RES_Q / RES_BIT | R | head of FIFO: integrated I, Q (signed 32) and bit |
| 38 | RES_POP | W | any write removes the head entry (wait a few cycles before next read) |
| 3C | T1_SHIFT | RW | twin: T1 = 2^n cycles (0 = no decay) |
| 40 | QS_GAIN | RW | twin: rotation per unit drive (Q16, default 10240) |
| 44 | NOISE_SHIFT | RW | twin: readout noise halving (0 = max noise, 15 = none) |
| 48 | RO_AMP | RW | twin: readout tone amplitude (default 4096) |
| 4C | INSTR_ADDR | W | program write pointer (auto-increments) |
| 50 / 54 | INSTR_LO / INSTR_HI | W | low/high 32 bits; writing HI stores the word |
| 58 | ENV_ADDR | W | envelope write pointer (auto-increments) |
| 5C | ENV_DATA | W | signed 16-bit sample, stored on write |
| 60 | VERSION | R | 0x51420001 |
