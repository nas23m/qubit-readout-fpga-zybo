"""Host driver. Backends: 'sim' (Python emulator), 'pynq' (PYNQ Overlay), 'mmap' (/dev/mem on Linux)."""
import time, numpy as np
from . import regmap as R
import os

class _Mmap:
    def __init__(self, base=R.BASE_ADDR, size=0x1000):
        import mmap, os, struct
        self.struct = struct; fd = os.open("/dev/mem", os.O_RDWR | os.O_SYNC)
        self.m = mmap.mmap(fd, size, offset=base)
    def read32(self, o): return self.struct.unpack("<I", self.m[o:o+4])[0]
    def write32(self, o, v): self.m[o:o+4] = self.struct.pack("<I", v & 0xFFFFFFFF)

class _Pynq:
    def __init__(self, bit="qubit.bit", ip="qc"):
        from pynq import Overlay, MMIO
        self.ol = Overlay(bit); base = self.ol.ip_dict[ip]["phys_addr"]; self.m = MMIO(base, 0x1000)
    def read32(self, o): return self.m.read(o)
    def write32(self, o, v): self.m.write(o, v & 0xFFFFFFFF)
class _Xsct:
    """PC only: access over USB-JTAG through Xilinx XSCT (no Linux / SD / Ethernet)."""
    def __init__(self, xsct="xsct", init_tcl="sw/overlay/init.tcl", base=R.BASE_ADDR):
        import subprocess
        self.base = base
        self.p = subprocess.Popen([xsct], stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                                  stderr=subprocess.STDOUT, text=True, bufsize=1, shell=(os.name == "nt"))
        out = self._cmd("if {[catch {source {%s}} e]} {puts \"XSCT_ERROR: $e\"} else {puts INIT_DONE}" % os.path.abspath(init_tcl).replace("\\", "/"))
        if "INIT_DONE" not in out: raise RuntimeError("XSCT init failed:\n" + out)
    def _cmd(self, c):
        self.p.stdin.write(c + "\nputs __END__\n"); self.p.stdin.flush(); out = []
        while True:
            l = self.p.stdout.readline()
            if not l: raise RuntimeError("xsct stopped:\n" + "".join(out))
            if l.strip().endswith("__END__"): return "".join(out)
            out.append(l)
    def read32(self, o):
        out = self._cmd("puts [mrd -force 0x%X]" % (self.base + o))
        for line in out.splitlines():
            if ":" in line:
                try: return int(line.split(":")[1].split()[0], 16)
                except ValueError: pass
        raise RuntimeError("mrd failed, XSCT said:\n" + out)
    def write32(self, o, v):
        out = self._cmd("mwr -force 0x%X 0x%X" % (self.base + o, v & 0xFFFFFFFF))
        if "rror" in out: raise RuntimeError("mwr failed:\n" + out)
class FPGA:
    def __init__(self, backend="sim", **kw):
        if backend == "sim":
            from .sim_backend import SimBackend; self.b = SimBackend(**kw)
        elif backend == "pynq": self.b = _Pynq(**kw)
        elif backend == "mmap": self.b = _Mmap(**kw)
        elif backend == "xsct": self.b = _Xsct(**kw)
        else: raise ValueError(backend)
        v = self.read(R.VERSION); assert v == R.VERSION_ID, f"bad version 0x{v:08X} (bitstream/base address wrong?)"
    def write(self, off, val): self.b.write32(off, int(val))
    def read(self, off): return self.b.read32(off)
    def configure(self, **kw):
        for k, v in kw.items(): self.write(getattr(R, k.upper()), v)
    def load_program(self, words):
        self.write(R.INSTR_ADDR, 0)
        for w in words: self.write(R.INSTR_LO, w & 0xFFFFFFFF); self.write(R.INSTR_HI, w >> 32)
    def load_envelope(self, samples):
        self.write(R.ENV_ADDR, 0)
        for s in np.asarray(samples, np.int16): self.write(R.ENV_DATA, int(s) & 0xFFFF)
        self.write(R.PULSE_LEN, len(samples))
    def run(self, timeout=30.0):
        self.write(R.CTRL, R.CTRL_FIFO_CLR); self.write(R.CTRL, R.CTRL_START); t0 = time.time()
        while not (self.read(R.STATUS) & R.ST_DONE):
            if time.time() - t0 > timeout: raise TimeoutError("program did not finish")
    def results(self):
        n = self.read(R.RES_COUNT); I, Q, B = [], [], []
        s32 = lambda x: x - (1 << 32) if x & 0x80000000 else x
        for _ in range(n):
            I.append(s32(self.read(R.RES_I))); Q.append(s32(self.read(R.RES_Q))); B.append(self.read(R.RES_BIT) & 1)
            self.write(R.RES_POP, 1)
        return np.array(I), np.array(Q), np.array(B)
