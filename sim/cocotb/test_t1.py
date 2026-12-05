import cocotb
from common import *
@cocotb.test()
async def t1(dut):
    """pi pulse then wait: P1 decays exponentially with T1 = 2**t1_shift = 512 cycles"""
    hw = await setup(dut); await hw.cfg(amp=PI_AMP); p = []
    for d in (0, 512, 1500):
        p.append(await hw.p1(E.prog_t1(PLEN, d, RELAX), 40)); dut._log.info(f"delay={d} P1={p[-1]:.2f}")
    assert p[0] > 0.7 and p[1] < p[0] - 0.15 and p[2] < 0.2, p
