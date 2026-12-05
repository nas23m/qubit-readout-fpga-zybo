"""NumPy golden model of the DSP blocks (bit-accurate where it matters)."""
import numpy as np
SIN = np.round(32767 * np.sin(2 * np.pi * np.arange(1024) / 1024)).astype(np.int64)
def nco(n, fw):
    acc = (np.arange(n, dtype=np.uint64) * np.uint64(fw)) & np.uint64(0xFFFFFFFF)
    idx = (acc >> np.uint64(22)).astype(np.int64)
    return SIN[idx], SIN[(idx + 256) & 1023]
def demod(x, c, s): return x * c, -(x * s)
def boxcar_decimate(x, log2r=2):
    r = 1 << log2r; n = len(x) // r * r
    return x[:n].reshape(-1, r).sum(1) >> log2r
def integrate(x, n): return np.sum(x[:n])
