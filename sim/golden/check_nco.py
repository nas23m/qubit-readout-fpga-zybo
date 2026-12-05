"""Compare nco_out.txt (from tb_nco_dds) with the NumPy model. usage: python check_nco.py nco_out.txt"""
import sys, numpy as np
sys.path.insert(0, __file__.rsplit("/", 1)[0])
from dsp_ref import nco
d = np.loadtxt(sys.argv[1] if len(sys.argv) > 1 else "nco_out.txt", dtype=np.int64)
s, c = nco(len(d) + 30, 0x1999999A)
n = len(d) - 20
for lag in range(-4, 6):          # alignment depends on reset release / pipeline; any constant lag is fine
    a = d[10:10 + n]; b_s = s[10 + lag:10 + lag + n]; b_c = c[10 + lag:10 + lag + n]
    if np.max(np.abs(a[:, 0] - b_s)) <= 1 and np.max(np.abs(a[:, 1] - b_c)) <= 1:
        print(f"NCO matches NumPy golden model (lag {lag}, max err <= 1 LSB) PASS"); sys.exit(0)
print("NCO MISMATCH"); sys.exit(1)
