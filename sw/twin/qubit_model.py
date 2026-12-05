"""Bit-level model of rtl/qubit_sim.vhd (shared by the software emulator and the golden tests).
theta: 16-bit phase, 32768 = pi.  p1 = sin^2(theta/2).  T1: per-cycle jump probability 2**-t1_shift."""
import numpy as np
_SIN = np.round(32767 * np.sin(2 * np.pi * np.arange(1024) / 1024)).astype(np.int64)
def p1_of(theta):
    c = _SIN[((int(theta) >> 6) + 256) & 1023]
    return (32768 - int(c)) / 65536.0
def drive_samples(env, amp):                 # pulse_gen.env_amp
    return (np.asarray(env, np.int64) * int(amp)) >> 15
def dtheta_samples(env, amp, gain):          # per-cycle rotation increments
    return (drive_samples(env, amp) * int(gain)) >> 16
def pi_amp(env, gain=10240):                  # amp that rotates by exactly pi (analytic, ignores T1)
    area = np.sum(np.asarray(env, np.float64)) / 32768.0
    return int(round(32768 / (area * gain / 65536.0)))
