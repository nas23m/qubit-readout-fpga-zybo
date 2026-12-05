import numpy as np, matplotlib.pyplot as plt
def iq_scatter(I, Q, bits=None, ax=None):
    ax = ax or plt.gca(); ax.scatter(I, Q, s=3, **({} if bits is None else dict(c=bits, cmap="coolwarm"))); ax.set_xlabel("I"); ax.set_ylabel("Q"); ax.axis("equal")
def hist(proj, thr=None):
    plt.hist(proj, 80);
    if thr is not None: plt.axvline(thr, color="k")
    plt.xlabel("projection")
