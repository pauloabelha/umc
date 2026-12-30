"""Finite interleaving checks for a guarded pair and an independent blue witness.
Standard library only. Each fork AND each sorter is one schedulable contact.
The checks look at all reachable finite states in small looping controllers.
"""
from collections import deque
from itertools import product

R, B = 0, 1
OUT = "-"
class Track:
    def __init__(self):
        self.nodes = {}
        self.init = 0
        self.bits = 0

    def add(self, name, branches, mask=0):
        assert name not in self.nodes, name
        self.nodes[name] = mask, branches
        return name

    def sort(self, name, red, blue):
        return self.add(name, (red, blue))

    def fork(self, name, lo, hi, initial=0):
        key = 1 << self.bits
        self.bits += 1
        if initial: self.init |= key
        return self.add(name, (lo, hi), key)

    def colour_fork(self, name, lo, hi):
        return self.fork(name, self.sort(name+".0", *lo), self.sort(name+".1", *hi))

    def gate(self, name, red, blue, first=R):
        arms = ((red, OUT), (OUT, blue))
        return self.colour_fork(name, arms[first], arms[1-first])

    def reverse(self, name, target):
        return self.gate(name, target, target, B)

    def choice(self, name, red_first, blue_first):
        x = self.reverse(name+"x", red_first)
        y2 = self.reverse(name+"y2", blue_first)
        y = self.gate(name+"y", y2, y2)
        f = self.colour_fork(name+"f", (x, y), (y, x))
        return self.gate(name, f, f)

    def switch(self, name, out0, out1, through, bit=0):
        # 'name' is sense, name+'T' is the blind toggle.
        h0 = self.reverse(name+"h0", out0)
        h1 = self.reverse(name+"h1", out1)
        ht = self.reverse(name+"ht", through)
        d0 = self.fork(name+"d0", self.sort(name+"0.0", h0, ht), self.sort(name+"0.1", h1, ht), bit)
        d1 = self.fork(name+"d1", self.sort(name+"1.0", ht, h0), self.sort(name+"1.1", ht, h1), bit)
        self.gate(name, d0, d1)
        self.gate(name+"T", d1, d0)

    def monitor(self, dest, singleton=False):
        # For the negative control, delete V from the witness protocol.
        names = "U" if singleton else "UV"
        sequence = [m+str(b) for b in range(2) for m in names]
        for k, s in enumerate(sequence):
            self.reverse("h"+s, sequence[k+1] if k+1<len(sequence) else dest)
            self.gate(s, s[0], "h"+s)
        for k,m in enumerate(names):
            self.colour_fork(m, ("h"+m+"0",names[(k+1)%len(names)]), ("h"+m+"1",OUT))

    def graph(self, start, with_witness=True):
        for _, targets in self.nodes.values():
            assert all(t in self.nodes or t==OUT for t in targets)
        # Represent marbles by their histories. The two blue marbles use exactly
        # the same routing rule everywhere, even when one is the witness.
        colours = (R,B,B) if with_witness else (R,B)
        initial = (self.init, (start,start,"U") if with_witness else (start,start))
        states = [initial]; ids = {initial:0}; graph = []
        for bits, positions in states:
            edges = []
            for i,p in enumerate(positions):
                if p == OUT: continue
                mask, succ = self.nodes[p]
                pos = succ[int(bool(bits & mask)) if mask else colours[i]]
                nxt = (bits^mask, positions[:i]+(pos,)+positions[i+1:])
                if nxt not in ids:
                    ids[nxt] = len(states)
                    states.append(nxt)
                edges.append((ids[nxt],i))
            graph.append(edges)
        return states, graph


def fair_scc(states, graph, omit=None):
    """Possible active-marble sets in fair infinite runs, by Kosaraju.
    'omit' may remove vertices only from candidate recurrent suffixes.
    """
    enabled = [omit is None or not omit(pos) for _,pos in states]
    rev = [[] for _ in states]
    for i,edges in enumerate(graph):
        for j,_ in edges: rev[j].append(i)
    seen = set(); order = []
    for v in range(len(states)):
        if not enabled[v] or v in seen: continue
        todo = [(v,False)]
        while todo:
            x, done = todo.pop()
            if done: order.append(x)
            elif x not in seen and enabled[x]:
                seen.add(x)
                todo.append((x,True))
                todo.extend((y,False) for y,_ in graph[x])
    seen.clear(); result = set()
    for v in reversed(order):
        if v in seen: continue
        todo = [v]; comp = set()
        while todo:
            x = todo.pop()
            if x in seen or not enabled[x]: continue
            seen.add(x); comp.add(x); todo.extend(rev[x])
        active = tuple(k for k,p in enumerate(states[v][1]) if p!=OUT)
        internal = {k for x in comp for y,k in graph[x] if y in comp}
        # Every non-exited marble needs a move within the component.
        # A closed walk joining one such edge per marble is fair.
        if internal and internal==set(active): result.add(active)
    return result


def check(label,t,start,expected,with_witness=True,check_suffix=False):
    states, graph = t.graph(start,with_witness)
    ans = fair_scc(states,graph)
    print(f"{label:31} {len(states):7} states, {sum(map(len,graph)):7} edges, fair sets {ans}")
    assert ans==expected,(label,ans,expected)
    if check_suffix:
        # In this case all checkpoint routes pass the X branch, whose red
        # contact location is deleted here only for recurrent suffixes.
        assert not fair_scc(states,graph,lambda p: p[0]=="Cx")
    return len(states),sum(map(len,graph))


def main():
    both={(0,1)}; all3={(0,1,2)}; none=set()
    total = []
    for x,y in product(("C",OUT),repeat=2):
        t=Track(); t.choice("C",x,y)
        total.append(check(f"choice loop -> {x},{y}",t,"C",both if "C" in (x,y) else none,False))
    for x,y in product(("U0","U1",OUT),repeat=2):
        t=Track(); t.choice("C",x,y); t.monitor("C")
        total.append(check(f"choice -> {x},{y}",t,"C",all3 if "U1" in (x,y) else none,check_suffix=(x=="U1" and y!="U1")))
    for h in range(5):
        t=Track(); start="S0" if h else "U0"
        for i in range(h):
            s = "S"+str(i)
            t.switch(s,"U1",s+"T","S"+str(i+1) if i+1<h else "U0")
        t.monitor(start)
        total.append(check(f"{h} checkpoints then ordinary",t,start,none))
    # Once acceptance is no longer reachable, unrestricted nondeterministic
    # delay in the ordinary tail must still fail the fairness test.
    t=Track(); t.switch("S","U1","ST","C"); t.choice("C","U0","U0"); t.monitor("S")
    total.append(check("one then ordinary choices",t,"S",none))
    t=Track(); t.monitor("U0",singleton=True)
    total.append(check("CONTROL one watched fork",t,"U0",both))
    print("Totals:",len(total),"cases,",sum(x for x,_ in total),"states,",sum(y for _,y in total),"edges")


if __name__=="__main__": main()
