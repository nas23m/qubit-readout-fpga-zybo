import cocotb
from common import *
@cocotb.test()
async def active_reset(dut):
    """pi/2 -> measure -> (if 1: 2x pi/2) -> measure : second measurement must be |0>"""
    hw = await setup(dut); await hw.cfg(amp=PI_AMP // 2)
    I, Qv, B = await hw.run_asm(E.prog_active_reset(PLEN, RELAX), 40)
    first, second = B[0::2], B[1::2]
    dut._log.info(f"P1 before={first.mean():.2f} after={second.mean():.2f}")
    assert len(B) == 80 and 0.2 < first.mean() < 0.8 and second.mean() < 0.15
