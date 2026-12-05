# run_board3.py
import numpy as np
from sw.drivers.fpga_if import FPGA
from sw.control.experiments import Experiment
from sw.control import calibration as C

f = FPGA('xsct', xsct=r'C:\AMDDesignTools\2025.2\Vitis\bin\xsct.bat')
e = Experiment(f, plen=64, sigma=10)
f.configure(t1_shift=10)                       # T1 = 1024 cycles (10.2 us); relax 6000 = 5.9 T1
a_pi = 8184

cal = C.readout_cal(e, a_pi, shots=100, relax=6000)
print("F0 %.3f  F1 %.3f" % (cal['F0'], cal['F1']))

delays = [0, 250, 500, 1000, 2000, 4000]
p, T = C.t1(e, a_pi, delays, shots=40, relax=8000)
print("T1 P1:", np.round(p, 2)); print("T1 fit: %.0f cycles; expected ~1024" % T)

print("active reset:", C.active_reset(e, a_pi // 2, shots=100, relax=6000))