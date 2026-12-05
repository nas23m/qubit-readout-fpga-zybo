import numpy as np
from ..drivers import regmap as R
from ..analysis import fit
from . import experiments as E

def readout_cal(exp, pi_amp, shots=400, relax=6000):
    """Measure |0> and |1> blobs, set rotation + threshold. Returns dict with fidelity."""
    exp.f.configure(amp=pi_amp)
    a0 = exp.run(E.prog_pulse_measure(exp.plen, relax).replace("PLAY\n", "NOP\n", 1), shots, rot_cos=0, rot_sin=32767, thr=0, amp=pi_amp)
    a1 = exp.run(E.prog_pulse_measure(exp.plen, relax), shots, amp=pi_amp)       # relax >> T1 so each shot starts in |0>
    m0 = np.array([a0[0].mean(), a0[1].mean()]); m1 = np.array([a1[0].mean(), a1[1].mean()])
    d = m1 - m0; ang = np.arctan2(d[1], d[0]); c, s = np.cos(ang), np.sin(ang)
    rc, rs = int(round(c * 32767)), int(round(s * 32767))
    proj = lambda a: (a[0] * rc + a[1] * rs) >> 15
    thr = int((proj(a0).mean() + proj(a1).mean()) / 2)
    exp.f.configure(rot_cos=rc & 0xFFFF, rot_sin=rs & 0xFFFF, thr=thr & 0xFFFFFFFF)
    f0 = float(np.mean(proj(a0) <= thr)); f1 = float(np.mean(proj(a1) > thr))
    return dict(rot_cos=rc, rot_sin=rs, thr=thr, F0=f0, F1=f1, fidelity=(f0 + f1) / 2, blobs=(a0, a1))

def rabi(exp, amps, shots=100, relax=6000):
    p = np.array([exp.p1(E.prog_pulse_measure(exp.plen, relax), shots, amp=int(a)) for a in amps])
    A, a_pi, c = fit.fit_rabi(np.asarray(amps, float), p); return p, a_pi

def t1(exp, pi_amp, delays, shots=100, relax=8000):
    p = np.array([exp.p1(E.prog_t1(exp.plen, int(d), relax), shots, amp=pi_amp) for d in delays])
    A, T, c = fit.fit_t1(np.asarray(delays, float), p); return p, T

def active_reset(exp, half_pi_amp, shots=200, relax=6000):
    I, Q, B = exp.run(E.prog_active_reset(exp.plen, relax), shots, amp=half_pi_amp)
    first, second = B[0::2], B[1::2]
    return dict(p1_before=float(first.mean()), p1_after=float(second.mean()))
