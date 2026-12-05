import numpy as np
from ..compiler.assembler import assemble
from ..drivers import regmap as R
from . import pulses

def prog_pulse_measure(plen, relax):
    return f"start:\n PLAY\n WAIT {plen+4}\n ACQUIRE\n WAIT {relax}\n LOOP start\n HALT\n"
def prog_t1(plen, delay, relax):
    return f"start:\n PLAY\n WAIT {plen+4+delay}\n ACQUIRE\n WAIT {relax}\n LOOP start\n HALT\n"
def prog_active_reset(plen, relax):
    """pi/2 pulse -> measure (collapse) -> if 1: two pi/2 pulses (= pi) -> measure again"""
    return (f"start:\n PLAY\n WAIT {plen+4}\n ACQUIRE\n BRANCH 0 second\n PLAY\n WAIT {plen+4}\n PLAY\n WAIT {plen+4}\n"
            f"second:\n ACQUIRE\n WAIT {relax}\n LOOP start\n HALT\n")

class Experiment:
    """Holds a FPGA + pulse shape; runs programs and returns (I, Q, bits)."""
    def __init__(self, fpga, plen=64, sigma=10, **cfg):
        self.f = fpga; self.plen = plen; self.env = pulses.to_int16(pulses.gaussian(plen, sigma))
        self.f.load_envelope(self.env); self.f.configure(**cfg)
    def run(self, asm, shots, **cfg):
        self.f.configure(shots=shots, **cfg); self.f.load_program(assemble(asm)); self.f.run(); return self.f.results()
    def p1(self, asm, shots, **cfg):
        return float(np.mean(self.run(asm, shots, **cfg)[2]))
