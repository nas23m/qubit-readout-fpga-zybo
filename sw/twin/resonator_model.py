"""Statistics of the integrated readout (matches the VHDL chain: demod -> /4 boxcar -> integrate -> >>16)."""
import numpy as np
def iq_stats(state, ro_amp, noise_shift, win):
    n = win >> 2
    K = ro_amp / 65536.0 * 32767.0**2
    mu_i, mu_q = 0.5 * K, (0.5 if state else -0.5) * K
    sig_n = (16384 >> noise_shift) / np.sqrt(3) if noise_shift < 15 else 0.0
    sig = sig_n * 32767 * np.sqrt(0.5) / 2 * np.sqrt(n)
    return n * mu_i / 65536.0, n * mu_q / 65536.0, sig / 65536.0
def sample_iq(rng, state, ro_amp, noise_shift, win):
    mi, mq, s = iq_stats(state, ro_amp, noise_shift, win)
    return int(rng.normal(mi, s)), int(rng.normal(mq, s))
