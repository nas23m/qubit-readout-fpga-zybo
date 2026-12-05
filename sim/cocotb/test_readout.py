import cocotb
from common import *
@cocotb.test()
async def readout(dut):
    """IQ blobs: |0> and |1> separate along Q; discriminator bit agrees with the prepared state"""
    hw = await setup(dut)
    await hw.cfg(amp=0); I0, Q0, B0 = await hw.run_asm(E.prog_pulse_measure(PLEN, RELAX), 40)
    await hw.cfg(amp=PI_AMP); I1, Q1, B1 = await hw.run_asm(E.prog_pulse_measure(PLEN, RELAX), 40)
    F0, F1 = (B0 == 0).mean(), (B1 == 1).mean()
    dut._log.info(f"F0={F0:.3f} F1={F1:.3f}  Q0={Q0.mean():.0f} Q1={Q1.mean():.0f}")
    assert F0 > 0.95 and F1 > 0.80 and Q1.mean() > 0 > Q0.mean() and Q1.mean() - Q0.mean() > 4 * Q0.std()
