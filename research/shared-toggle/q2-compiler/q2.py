"""Literal binary shared-bit primitive routing for Minsky Table 14.8-1, q2."""
from dataclasses import dataclass
from itertools import product
import json

@dataclass
class Network:
    wires: dict
    bits: dict
    count: int = 0

    def part(self, prefix, bit):
        name = f"{prefix}.{self.count}"
        self.count += 1
        self.bits[name] = bit
        return name

    def join(self, wire_from, wire_to):
        assert wire_from not in self.wires, wire_from
        self.wires[wire_from] = wire_to

    def pair(self, name, bit):
        a, b = [self.part(name, bit) for _ in range(2)]
        self.join((a, "L"), (b, "switch"))
        self.join((b, "L"), (a, "switch"))
        return [((b, "line"), ((a, 0), (a, 1))),
                ((a, "line"), ((b, 0), (b, 1)))]

    def duplicate(self, name, fun):
        """Ani Fig.12: old entry A payload, new B; aux both solid."""
        inp, outputs = fun
        (u, (u0, u1)), (l, (l0, l1)) = self.pair(name, True)
        for o in outputs:
            self.join(o, u)
        self.join(u1, l)
        self.join(l1, inp)
        return (inp, (l0,)), (l, (u0,))

    def group(self, name, initial, n):
        read, blind = self.pair(name, initial)
        lines = [blind]
        while len(lines) < n:
            lines.extend(self.duplicate(name + ".D", lines.pop(0)))
        return read, lines

    def execute(self, pos, state):
        state = dict(state)
        path = []
        seen = set()
        while isinstance(pos, tuple):
            key = (pos, tuple(state.values()))
            if key in seen:
                raise RuntimeError("internal loop")
            seen.add(key)
            site, port = pos
            old = state[site]
            out = (site, "L" if port == "line" else int(old))
            state[site] = not old
            path.append([site, port, int(old), out[1]])
            pos = self.wires[out]
        return pos, state, path

def compile(initial):
    g = Network({}, {})
    high, low = initial
    hc, hl = g.group("H", high, 3)
    l = [g.group("L"+str(k), low, 7) for k in range(2)]

    def link(port, dest):
        for o in port[1]:
            g.join(o, dest)

    # A global low blind flip sends the marble through both equal replicas.
    def low_flip(j, exit_):
        a, b = [l[k][1][j] for k in range(2)]
        link(a, b[0])
        link(b, exit_)
        return a[0]

    # Two independent nondestructive low read entries. Each reads its own
    # copy only after the opposite clone flips, then both are restored.
    d = {}
    for h in range(2):
        ro = l[h][0]
        tag = l[1-h][1][0]
        link(tag, ro[0])
        d[h] = tag[0]
        for b in range(2):
            g.join(ro[1][b], low_flip(1+2*h+b, f"case{h}{b}"))

    # Preserve high-bit identity by restoring through one separate line per
    # branch before entering that specific low-read inlet.
    for b in range(2):
        g.join(hc[1][b], hl[b][0])
        link(hl[b], d[b])

    # 00->01 R2, 10->11 R2 share a correction/exit.
    w_r2 = low_flip(5, "R2")
    w_l1 = low_flip(6, "L1")
    link(hl[2], "R6")

    # These are symbolic wire identifiers used only during static construction.
    # Resolve end-of-case connectors before execution, not via a runtime branch.
    continuation = {"case00":w_r2, "case10":w_r2,
                    "case01":w_l1, "case11":hl[2][0]}
    for o, d_ in list(g.wires.items()):
        if isinstance(d_, str) and d_ in continuation:
            g.wires[o] = continuation[d_]
    return g, hc[0]

TARGET = {(0,0): ("R2",(0,1)), (0,1): ("L1",(0,0)),
          (1,0): ("R2",(1,1)), (1,1): ("R6",(0,1))}

def main():
    results = []
    for start in product(range(2), repeat=2):
        g, entry = compile(start)
        state = g.bits
        symbol = start
        for repeat in range(4):
            out, state, path = g.execute(entry, state)
            exp_exit, wanted = TARGET[symbol]
            next_net, _ = compile(wanted)
            assert state == next_net.bits and out == exp_exit
            results.append(dict(initial=start, repeat=repeat, old=symbol,
                                out=out,new=wanted,ticks=len(path), trace=path))
            symbol = wanted
    graph, inlet = compile((0, 0))
    assert len(graph.wires) == 3 * graph.count
    # Cut a specific physical connection. The engine must fail, not
    # synthesize the missing hop or consult the independent table.
    del graph.wires[(inlet[0], "L")]
    try:
        graph.execute(inlet, graph.bits)
    except KeyError as cut:
        assert cut.args == ((inlet[0], "L"),)
    else:
        raise AssertionError("ablation unexpectedly executed")
    print(json.dumps(results, indent=2))

if __name__ == "__main__":
    main()
