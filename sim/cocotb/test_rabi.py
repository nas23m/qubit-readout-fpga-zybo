import cocotb
from common import *
@cocotb.test()
async def rabi(dut):
    """P1(amp) follows sin^2: ~0 at 0 and 2*pi_amp, ~1 at pi_amp (T1 = 512 cycles included)"""
    hw = await setup(dut); res = {}
    for k in (0, 0.5, 1.0, 2.0):
        await hw.cfg(amp=int(k * PI_AMP)); res[k] = await hw.p1(E.prog_pulse_measure(PLEN, RELAX), 40)
        dut._log.info(f"amp={k:.1f} pi -> P1={res[k]:.2f}")
    assert res[0] < 0.1 and res[1.0] > 0.75 and 0.25 < res[0.5] < 0.75 and res[2.0] < 0.3, res
