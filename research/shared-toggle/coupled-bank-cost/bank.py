"""Explicit mechanically shared bit-bank interface hypothesis, not physics."""
from dataclasses import dataclass
from itertools import product
import json
from pathlib import Path
from cell import ENC,DEC,EXPECT
from minsky import TABLE

@dataclass
class Bank:
    # One proposed retained shaft-detent angle per bank, no extra software bits.
    name: str
    selectors: set
    actuators: set

    def contact(self, port, angle):
        if port in self.selectors:
            return (self.name, port, angle), angle
        if port in self.actuators:
            return (self.name, port, "through"), 1-angle
        raise ValueError(port)

def compile_bank():
    routes={}
    banks={n:Bank(n,set(),set()) for n in ("H","L")}
    def add(n,kind,key):
        port = (kind,key)
        bank = banks[n]
        (bank.selectors if kind=="read" else bank.actuators).add(port)
        return (n,port)

    entry={q:add("H","read",q) for q in range(1,8)}
    for q,(_, h_port) in entry.items():
        for hi in (0,1):
            n,l_port = add("L","read",(q,hi))
            routes["H",h_port,hi]=n,l_port
            for lo in (0,1):
                ins=TABLE[DEC[hi,lo]][q-1]
                dest = "halt" if ins is None else ins[1:]
                hnew,lnew=(hi,lo) if ins is None else ENC[ins[0]]
                if lnew!=lo:
                    a,p=add("L","flip",dest)
                    routes[a,p,"through"]=dest
                    dest=a,p
                if hnew!=hi:
                    a,p=add("H","flip",dest)
                    routes[a,p,"through"]=dest
                    dest=a,p
                routes["L",l_port,lo]=dest
    assert len(routes)==sum(2*len(b.selectors)+len(b.actuators) for b in banks.values())
    return banks,routes,entry

def run(banks, wires, start, state):
    angle=dict(zip(("H","L"),state))
    pos=start
    trace=[]
    while not isinstance(pos,str):
        if len(trace)>=4:
            raise RuntimeError("excess primitive contacts")
        n,p=pos
        old=angle[n]
        out,angle[n]=banks[n].contact(p,old)
        pos=wires[out]
        trace.append(dict(bank=n,lane=p,old=old,new=angle[n],wire=out))
    return pos, tuple(angle.values()), trace

def check():
    banks,wires,entry=compile_bank()
    prior=json.loads(Path(__file__).with_name("summary.json").read_text())
    out=[]
    for index, r in enumerate(prior["cases"]):
        state=ENC[r["start"]] if index==0 or r["start"]!=prev_start or r["word"]!=prev_word else state
        e,state,trace=run(banks,wires,entry[r["q"]],state)
        assert (e,state)==(r["exit"],ENC[r["new"]])
        assert DEC[trace[0]["old"],trace[1]["old"]]==r["old"]
        prev_start,prev_word=r["start"],r["word"]
        out.append(dict(q=r["q"],old=r["old"],new=r["new"],exit=e,contacts=len(trace),trace=trace))
    for start in product(range(2),repeat=2):
        for q in range(1,8):
            dest,sym=EXPECT[q-1][list(ENC).index(DEC[start])].split("/")
            assert run(banks,wires,entry[q],start)[:2]==(dest,ENC[sym])
    for q,(n,p) in entry.items():
        cut=dict(wires)
        del cut[n,p,0]
        try:
            run(banks,cut,entry[q],(0,0))
        except KeyError as error:
            assert error.args==((n,p,0),)
        else:
            raise AssertionError("cut escaped")
    print(json.dumps(dict(
        route_slots=len(wires), input_cuts_rejected=len(entry),
        banks={k:dict(selectors=len(b.selectors),actuators=len(b.actuators)) for k,b in banks.items()},
        slots=[(a,b) for a,b in wires.items()], cases=out),separators=(",",":")))

if __name__=="__main__":
    check()
