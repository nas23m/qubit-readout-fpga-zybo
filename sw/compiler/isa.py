"""Instruction set: 64-bit word = op(8) | ch(8) | arg(48). Mirrors rtl/qubit_pkg.vhd."""
OPS = {"NOP":0x00,"PLAY":0x01,"WAIT":0x02,"ACQUIRE":0x03,"BRANCH":0x04,"JUMP":0x05,"SYNC":0x06,"LOOP":0x07,"HALT":0xFF}
def encode(op, ch=0, arg=0):
    return (OPS[op] << 56) | ((ch & 0xFF) << 48) | (arg & ((1 << 48) - 1))
