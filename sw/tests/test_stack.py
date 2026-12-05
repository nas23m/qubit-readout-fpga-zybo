"""Software-stack regression on the emulator:  python -m pytest sw/tests   (run from repo root)"""
import sys, pathlib, numpy as np
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[2]))
from sw.drivers.fpga_if import FPGA
from sw.control.experiments import Experiment
from sw.control import calibration as C
from sw.twin import qubit_model as Q

def make(t1=10):
    f = FPGA("sim"); f.configure(t1_shift=t1); return Experiment(f, plen=64, sigma=10)

def test_assembler():
    from sw.compiler.assembler import assemble
    p = assemble("a:\n PLAY\n WAIT 5\n BRANCH 1 a\n HALT")
    assert len(p) == 4 and p[2] & 0xFFFF == 0 and (p[1] & 0xFFFF) == 5

def test_rabi_pi_amp():
    e = make(); pi = Q.pi_amp(e.env)
    amps = np.linspace(0, min(2.0 * pi, 32000), 17); p, a_pi = C.rabi(e, amps, shots=120)
    assert abs(a_pi - pi) / pi < 0.08, (a_pi, pi)

def test_readout_fidelity():
    e = make(); pi = Q.pi_amp(e.env); r = C.readout_cal(e, pi, shots=300)
    assert r["fidelity"] > 0.95, r["fidelity"]

def test_t1_fit():
    e = make(); pi = Q.pi_amp(e.env); p, T = C.t1(e, pi, np.linspace(0, 3000, 12), shots=150)
    assert 0.6 * 2**10 < T < 1.6 * 2**10, T

def test_active_reset():
    e = make(); pi = Q.pi_amp(e.env); C.readout_cal(e, pi, shots=200)
    r = C.active_reset(e, pi // 2, shots=300)
    assert r["p1_after"] < 0.15 and 0.3 < r["p1_before"] < 0.7, r
