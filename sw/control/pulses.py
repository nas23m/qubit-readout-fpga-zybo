import numpy as np
def gaussian(n, sigma): x = np.arange(n) - (n - 1) / 2; return np.exp(-x**2 / (2 * sigma**2))
def drag(n, sigma, beta): g = gaussian(n, sigma); return g, beta * np.gradient(g)
def square(n): return np.ones(n)
def to_int16(w): return np.round(np.clip(w, -1, 1) * 32767).astype(np.int16)
