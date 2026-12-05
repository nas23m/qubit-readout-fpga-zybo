import json, os, time
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from sw.drivers.fpga_if import FPGA
from sw.control.experiments import Experiment, prog_pulse_measure, prog_t1
from sw.control import calibration as C
from sw.analysis import fit

XSCT   = r"C:\AMDDesignTools\2025.2\Vitis\bin\xsct.bat"
OUT    = "results"; os.makedirs(OUT, exist_ok=True)
T1_SHIFT, RELAX = 12, 20000          # T1 = 4096 cycles = 41 us; relax ~5 T1 so every shot starts in |0>
AMPS   = np.linspace(0, 16000, 25);  SHOTS_RABI = 60
DELAYS = np.array([0, 1000, 2000, 3000, 4000, 6000, 8000, 12000, 16000]); SHOTS_T1 = 60
SHOTS_RO, SHOTS_AR = 400, 400        # lower these if it takes too long

plt.rcParams.update({"font.size": 13, "axes.spines.top": False, "axes.spines.right": False,
                     "axes.grid": True, "grid.alpha": .25, "figure.facecolor": "white"})
BLUE, ORANGE, GREEN, GREY = "#2563eb", "#f97316", "#16a34a", "#6b7280"
t0 = time.time()
def log(m): print("[%5.0fs] %s" % (time.time() - t0, m), flush=True)

f = FPGA('xsct', xsct=XSCT)
e = Experiment(f, plen=64, sigma=10)
f.configure(t1_shift=T1_SHIFT)

# ---- 1. Rabi -------------------------------------------------------------
log("Rabi sweep")
p_rabi = np.array([e.p1(prog_pulse_measure(64, RELAX), SHOTS_RABI, amp=int(a)) for a in AMPS])
A, a_pi, c = fit.fit_rabi(AMPS, p_rabi)
a_pi = int(a_pi); log("pi amplitude = %d" % a_pi)

# ---- 2. Readout calibration ---------------------------------------------
log("Readout calibration")
cal = C.readout_cal(e, a_pi, shots=SHOTS_RO, relax=RELAX)
a0, a1 = cal["blobs"]; log("F0 %.3f  F1 %.3f" % (cal["F0"], cal["F1"]))

# ---- 3. T1 ---------------------------------------------------------------
log("T1 sweep")
p_t1 = np.array([e.p1(prog_t1(64, int(d), RELAX), SHOTS_T1, amp=a_pi) for d in DELAYS])
At, T1c, ct = fit.fit_t1(DELAYS.astype(float), p_t1)
log("T1 = %.0f cycles = %.1f us" % (T1c, T1c * 0.01))

# ---- 4. Active reset -----------------------------------------------------
log("Active reset")
ar = C.active_reset(e, a_pi // 2, shots=SHOTS_AR, relax=RELAX); log(str(ar))

# ---- save data -----------------------------------------------------------
res = dict(pi_amp=a_pi, F0=cal["F0"], F1=cal["F1"], fidelity=cal["fidelity"],
           T1_cycles=float(T1c), T1_us=float(T1c * 0.01), T1_expected_us=2 ** T1_SHIFT * 0.01,
           p1_before_reset=ar["p1_before"], p1_after_reset=ar["p1_after"],
           clock_MHz=100, carrier_MHz=10, pulse_ns=640, readout_window_ns=4000,
           shots=dict(rabi=SHOTS_RABI, t1=SHOTS_T1, readout=SHOTS_RO, reset=SHOTS_AR))
json.dump(res, open(f"{OUT}/results.json", "w"), indent=2)
np.savez(f"{OUT}/raw.npz", amps=AMPS, p_rabi=p_rabi, delays=DELAYS, p_t1=p_t1,
         I0=a0[0], Q0=a0[1], I1=a1[0], Q1=a1[1])

# ---- plots ---------------------------------------------------------------
def err(p, n): return np.sqrt(np.clip(p * (1 - p), 0.01, None) / n)

def plot_rabi(ax):
    x = np.linspace(0, AMPS.max(), 300)
    ax.errorbar(AMPS, p_rabi, err(p_rabi, SHOTS_RABI), fmt="o", color=BLUE, capsize=2, label="measured")
    ax.plot(x, c + A * (1 - np.cos(np.pi * x / a_pi)) / 2, color=ORANGE, lw=2, label="fit")
    ax.axvline(a_pi, color=GREY, ls="--"); ax.text(a_pi, .02, "  pi pulse = %d" % a_pi, color=GREY)
    ax.set(title="Rabi oscillation", xlabel="Pulse amplitude (DAC units)", ylabel="P(|1>)", ylim=(-.05, 1.05)); ax.legend(loc="upper right")

def plot_iq(ax):
    ax.scatter(a0[0], a0[1], s=8, alpha=.5, color=BLUE, label="prepared |0>  (F0=%.2f)" % cal["F0"])
    ax.scatter(a1[0], a1[1], s=8, alpha=.5, color=ORANGE, label="prepared |1>  (F1=%.2f)" % cal["F1"])
    n = np.array([cal["rot_cos"], cal["rot_sin"]]) / 32767.0; tdir = np.array([-n[1], n[0]])
    L = max(np.ptp(np.r_[a0[0], a1[0]]), np.ptp(np.r_[a0[1], a1[1]]))
    p0 = n * cal["thr"]; ax.plot(*zip(p0 - L * tdir, p0 + L * tdir), color="k", ls="--", lw=1.5, label="decision threshold")
    ax.set(title="Single-shot readout (I/Q plane)", xlabel="I (a.u.)", ylabel="Q (a.u.)"); ax.legend(loc="best", fontsize=10)

def plot_t1(ax):
    us = DELAYS * 0.01; x = np.linspace(0, DELAYS.max(), 300)
    ax.errorbar(us, p_t1, err(p_t1, SHOTS_T1), fmt="o", color=BLUE, capsize=2, label="measured")
    ax.plot(x * 0.01, At * np.exp(-x / T1c) + ct, color=ORANGE, lw=2, label="fit: T1 = %.1f us" % (T1c * 0.01))
    ax.set(title="T1 relaxation", xlabel="Delay before readout (us)", ylabel="P(|1>)", ylim=(-.05, 1.05)); ax.legend()

def plot_reset(ax):
    v = [ar["p1_before"], ar["p1_after"]]
    b = ax.bar(["before feedback", "after feedback"], v, color=[ORANGE, GREEN], width=.55)
    for r, y in zip(b, v): ax.text(r.get_x() + r.get_width() / 2, y + .02, "%.2f" % y, ha="center", fontweight="bold")
    ax.set(title="Active reset (real-time feedback)", ylabel="P(|1>)", ylim=(0, 1))

for name, fn in [("rabi", plot_rabi), ("readout_iq", plot_iq), ("t1", plot_t1), ("active_reset", plot_reset)]:
    fig, ax = plt.subplots(figsize=(7, 5)); fn(ax); fig.tight_layout(); fig.savefig(f"{OUT}/{name}.png", dpi=200); plt.close(fig)

fig, axs = plt.subplots(2, 2, figsize=(14, 10))
for ax, fn in zip(axs.ravel(), [plot_rabi, plot_iq, plot_t1, plot_reset]): fn(ax)
fig.suptitle("FPGA qubit control & readout on a Zybo Z7-10  (digital-twin qubit, 100 MHz)", fontsize=16, fontweight="bold")
fig.tight_layout(rect=(0, 0, 1, .96)); fig.savefig(f"{OUT}/dashboard.png", dpi=200)
log("done -> %s/" % OUT)
print(json.dumps(res, indent=2))