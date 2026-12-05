"""Text assembler with labels.
  PLAY | WAIT n | ACQUIRE | BRANCH <0|1> label | JUMP label | SYNC t | LOOP label | HALT | NOP
BRANCH b L : jump to L if the last measured bit == b.   LOOP L : repeat (SHOTS register) times."""
from .isa import encode
def assemble(src):
    lines = []
    for raw in src.splitlines():
        t = raw.split("#")[0].strip()
        if t: lines.append(t)
    labels, ins = {}, []
    for t in lines:
        if t.endswith(":"): labels[t[:-1]] = len(ins)
        else: ins.append(t.split())
    prog = []
    for t in ins:
        op = t[0].upper(); a = t[1:]
        res = lambda x: labels[x] if x in labels else int(x, 0)
        if op == "BRANCH": prog.append(encode(op, int(a[0]), res(a[1])))
        elif op in ("JUMP", "LOOP"): prog.append(encode(op, 0, res(a[0])))
        elif op in ("WAIT", "SYNC"): prog.append(encode(op, 0, int(a[0], 0)))
        else: prog.append(encode(op))
    return prog
