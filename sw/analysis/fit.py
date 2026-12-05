import numpy as np
from scipy.optimize import curve_fit
def fit_rabi(amp, p1):
    f = lambda a, A, a_pi, c: c + A * (1 - np.cos(np.pi * a / a_pi)) / 2
    best = None
    for g in np.linspace(0.3, 2, 8) * amp[np.argmax(p1)] if np.max(p1) > 0.3 else [amp.max()]:
        try:
            p, _ = curve_fit(f, amp, p1, p0=[1, g, 0]); err = np.sum((f(amp, *p) - p1) ** 2)
            if best is None or err < best[0]: best = (err, p)
        except Exception: pass
    return best[1]                       # A, pi_amp, offset
def fit_t1(t, p1):
    f = lambda t, A, T, c: A * np.exp(-t / T) + c
    p, _ = curve_fit(f, t, p1, p0=[p1[0] - p1[-1], t[len(t)//3] + 1, p1[-1]]); return p   # A, T1, offset
