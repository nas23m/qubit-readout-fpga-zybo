"""cocotb helpers: AXI4-Lite master + hardware-in-the-loop FPGA object (same API as sw.drivers.fpga_if)."""
import sys, pathlib, numpy as np, cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, FallingEdge, ClockCycles
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[2]))
from sw.drivers import regmap as R
from sw.compiler.assembler import assemble
from sw.control import pulses, experiments as E
from sw.twin import qubit_model as Q

class Bus:
    def __init__(self, dut): self.d = dut; self.clk = dut.s_axi_aclk
    async def reset(self):
        d = self.d
        for s in (d.s_axi_awvalid, d.s_axi_wvalid, d.s_axi_arvalid, d.s_axi_bready, d.s_axi_rready): s.value = 0
        d.s_axi_wstrb.value = 15; d.s_axi_awaddr.value = 0; d.s_axi_araddr.value = 0; d.s_axi_wdata.value = 0
        d.s_axi_aresetn.value = 0; await ClockCycles(self.clk, 5); d.s_axi_aresetn.value = 1; await ClockCycles(self.clk, 5)
    async def write(self, a, v):
        d = self.d; await FallingEdge(self.clk)
        d.s_axi_awaddr.value = a; d.s_axi_wdata.value = int(v) & 0xFFFFFFFF; d.s_axi_awvalid.value = 1; d.s_axi_wvalid.value = 1
        while True:
            await FallingEdge(self.clk)
            if d.s_axi_awready.value == 1 and d.s_axi_wready.value == 1: break
        await RisingEdge(self.clk); d.s_axi_awvalid.value = 0; d.s_axi_wvalid.value = 0; d.s_axi_bready.value = 1
        while True:
            await FallingEdge(self.clk)
            if d.s_axi_bvalid.value == 1: break
        await RisingEdge(self.clk); d.s_axi_bready.value = 0
    async def read(self, a):
        d = self.d; await FallingEdge(self.clk)
        d.s_axi_araddr.value = a; d.s_axi_arvalid.value = 1
        while True:
            await FallingEdge(self.clk)
            if d.s_axi_arready.value == 1: break
        await RisingEdge(self.clk); d.s_axi_arvalid.value = 0; d.s_axi_rready.value = 1
        while True:
            await FallingEdge(self.clk)
            if d.s_axi_rvalid.value == 1: break
        v = int(d.s_axi_rdata.value); await RisingEdge(self.clk); d.s_axi_rready.value = 0; return v

class HW:
    """Async twin of sw.drivers.FPGA, talking to the simulated RTL."""
    def __init__(self, dut): self.bus = Bus(dut); self.clk = dut.s_axi_aclk
    async def start(self):
        cocotb.start_soon(Clock(self.clk, 10, units="ns").start()); await self.bus.reset()
        assert await self.bus.read(R.VERSION) == R.VERSION_ID
    async def cfg(self, **kw):
        for k, v in kw.items(): await self.bus.write(getattr(R, k.upper()), v)
    async def load_env(self, env):
        await self.bus.write(R.ENV_ADDR, 0)
        for s in env: await self.bus.write(R.ENV_DATA, int(s) & 0xFFFF)
        await self.bus.write(R.PULSE_LEN, len(env))
    async def run_asm(self, asm, shots):
        await self.bus.write(R.SHOTS, shots); await self.bus.write(R.INSTR_ADDR, 0)
        for w in assemble(asm):
            await self.bus.write(R.INSTR_LO, w & 0xFFFFFFFF); await self.bus.write(R.INSTR_HI, w >> 32)
        await self.bus.write(R.CTRL, R.CTRL_FIFO_CLR); await self.bus.write(R.CTRL, R.CTRL_START)
        for _ in range(100000):
            await ClockCycles(self.clk, 300)
            if (await self.bus.read(R.STATUS)) & R.ST_DONE: break
        else: raise TimeoutError
        n = await self.bus.read(R.RES_COUNT); I, Qv, B = [], [], []
        s32 = lambda x: x - (1 << 32) if x & 0x80000000 else x
        for _ in range(n):
            I.append(s32(await self.bus.read(R.RES_I))); Qv.append(s32(await self.bus.read(R.RES_Q)))
            B.append((await self.bus.read(R.RES_BIT)) & 1); await self.bus.write(R.RES_POP, 1)
        return np.array(I), np.array(Qv), np.array(B)
    async def p1(self, asm, shots): return float(np.mean((await self.run_asm(asm, shots))[2]))

ENV = pulses.to_int16(pulses.gaussian(64, 10)); PI_AMP = Q.pi_amp(ENV); PLEN = 64; RELAX = 3000
async def setup(dut):
    hw = HW(dut); await hw.start(); await hw.load_env(ENV); await hw.cfg(t1_shift=9); return hw
