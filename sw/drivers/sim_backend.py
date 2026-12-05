"""Pure-Python emulator of the FPGA register interface (no board / no HDL simulator needed).
Statistically equivalent to the RTL digital twin; use it to develop notebooks on the PC."""
import numpy as np
from . import regmap as R
from ..twin import qubit_model as Q, resonator_model as RM

class SimBackend:
    def __init__(self, seed=1):
        self.rng = np.random.default_rng(seed)
        self.r = {R.FREQ:0x1999999A, R.AMP:16384, R.PULSE_LEN:64, R.WIN_LEN:400, R.THR:0, R.ROT_COS:0, R.ROT_SIN:32767,
                  R.SHOTS:1, R.T1_SHIFT:12, R.QS_GAIN:10240, R.NOISE_SHIFT:0, R.RO_AMP:4096}
        self.imem = [0] * 512; self.env = [0] * 1024; self.ia = 0; self.ea = 0; self.ilo = 0
        self.fifo = []; self.done = 0; self.theta = 0; self.last = 0
    # ---- bus ----
    def read32(self, o):
        if o == R.VERSION: return R.VERSION_ID
        if o == R.STATUS: return (self.done << 1) | (self.last << 3)
        if o == R.RES_COUNT: return len(self.fifo)
        if o in (R.RES_I, R.RES_Q, R.RES_BIT):
            if not self.fifo: return 0
            i, q, b = self.fifo[0]; return {R.RES_I: i, R.RES_Q: q, R.RES_BIT: b}[o] & 0xFFFFFFFF
        return self.r.get(o, 0) & 0xFFFFFFFF
    def write32(self, o, v):
        v &= 0xFFFFFFFF
        if o == R.CTRL:
            if v & 2: self.fifo.clear()
            if v & 1: self._run()
        elif o == R.RES_POP:
            if self.fifo: self.fifo.pop(0)
        elif o == R.INSTR_ADDR: self.ia = v & 511
        elif o == R.INSTR_LO: self.ilo = v
        elif o == R.INSTR_HI: self.imem[self.ia] = (v << 32) | self.ilo; self.ia = (self.ia + 1) & 511
        elif o == R.ENV_ADDR: self.ea = v & 1023
        elif o == R.ENV_DATA:
            self.env[self.ea] = v - 65536 if v & 0x8000 else v; self.ea = (self.ea + 1) & 1023
        else: self.r[o] = v
    # ---- behaviour ----
    def _s16(self, v): v &= 0xFFFF; return v - 65536 if v & 0x8000 else v
    def _decay(self, cycles):
        k = self.r[R.T1_SHIFT] & 31
        if k and self.theta and cycles > 0 and self.rng.random() > (1 - 2.0**-k) ** cycles: self.theta = 0
    def _pulse(self):
        n = self.r[R.PULSE_LEN] & 1023
        if n == 0: return
        d = Q.dtheta_samples(self.env[:n], self._s16(self.r[R.AMP]), self.r[R.QS_GAIN])
        k = self.r[R.T1_SHIFT] & 31; th = self.theta
        j = self.rng.geometric(2.0**-k) - 1 if k and th else n
        if j < n: th = 0; d = d[j + 1:]
        self.theta = (th + int(d.sum())) & 0xFFFF
    def _measure(self):
        ms = 1 if self.rng.integers(0, 65536) < int(Q.p1_of(self.theta) * 65536) else 0
        self.theta = 32768 if ms else 0
        i, q = RM.sample_iq(self.rng, ms, self._s16(self.r[R.RO_AMP]), self.r[R.NOISE_SHIFT] & 15, self.r[R.WIN_LEN])
        rc, rs = self._s16(self.r[R.ROT_COS]), self._s16(self.r[R.ROT_SIN])
        thr = self.r[R.THR] - (1 << 32) if self.r[R.THR] & 0x80000000 else self.r[R.THR]
        bit = 1 if ((i * rc + q * rs) >> 15) > thr else 0
        self.fifo.append((i, q, bit)); self.last = bit
    def _run(self):
        pc, t, lcnt, pend, self.done, steps = 0, 0, self.r[R.SHOTS], 0, 0, 0
        pulse_end = 0
        def adv(dt):
            nonlocal t
            lo = max(t, pulse_end); self._decay(t + dt - lo); t += dt
        while steps < 5_000_000:
            steps += 1; w = self.imem[pc]; op = (w >> 56) & 255; ch = (w >> 48) & 255; arg = w & ((1 << 48) - 1)
            if op == 0xFF: self.done = 1; return
            if op == 0x01: self._pulse(); pulse_end = t + (self.r[R.PULSE_LEN] & 1023) + 4; adv(2); pc += 1
            elif op == 0x02: adv(2 + arg); pc += 1
            elif op == 0x03: adv(2); self._measure(); t += self.r[R.WIN_LEN] + 14; pc += 1
            elif op == 0x04: adv(2); pc = arg & 511 if self.last == (ch & 1) else pc + 1
            elif op == 0x05: adv(2); pc = arg & 511
            elif op == 0x06: t = max(t, arg); adv(2); pc += 1
            elif op == 0x07:
                adv(2)
                if lcnt > 1: lcnt -= 1; pc = arg & 511
                else: pc += 1
            else: adv(2); pc += 1
        raise RuntimeError("emulator: program did not halt")
