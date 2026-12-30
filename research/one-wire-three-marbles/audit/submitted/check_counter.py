"""Check the ten-switch flag, SET return detour, and unary INC/DECJZ.
Runs directly with Python 3. No third-party packages are required.
All switch paths are followed at the level of the sense/through switch.
"""
from itertools import product
from collections import Counter

# The three rows printed in Appendix C. Entries 2*i and 2*i+1 are S_i and T_i.
S0 = (9,17,"H1",11,"M0",3,"H0",19,"M1","E")
S1 = (13,5,5,1,9,1,13,3,17,3)
T  = (7,15,6,4,10,8,14,12,18,16)
PLAIN = S0,S1,T

# P=10, M=11. U=T_M S_P, V=T_P S_M. X starts at 1.
# X returns to U, U1 enters V, V1 enters X. U0 and V0 are distinct.
DUAL = (S0[:-1]+(23,"ZERO","E"), S1+(21,1), T+(22,20))

def initial(mark, table):
    return [int(mark),int(mark)]+[1]*(len(table[0])-2)

def trace(bits, table, entry):
    calls = []
    seen = set()
    while isinstance(entry,int):
        state = (entry,tuple(bits))
        assert state not in seen, "nonterminating switch cycle"
        seen.add(state)
        calls.append(entry)
        i, blind = divmod(entry,2)
        row = 2 if blind else bits[i]
        bits[i] ^= 1
        entry = table[row][i]
    return entry,calls

def check_flags():
    cases = 0
    for table in (PLAIN,DUAL):
        for mark,lane in product(range(2),repeat=2):
            bits = initial(mark,table)
            out,calls = trace(bits,table,2*lane)
            assert out == ("H" if mark else "M")+str(lane)
            assert bits == initial(0,table)
            assert len(calls) == (6 if mark else 10)
            cases += 1
        for entry in ((1,) if table==PLAIN else (1,21)):
            bits = initial(0,table)
            out,calls = trace(bits,table,entry)
            assert out == ("E" if entry==1 else "ZERO")
            assert bits == initial(1,table)
            assert len(calls) == (18 if table==PLAIN else 22)
            cases += 1
            print(len(bits),"switches, SET entry",entry,"->",out,"in",len(calls),"calls:",calls)
    print("Verified",cases,"flag contracts")

def table_at(i):
    return PLAIN if i else DUAL

class UnaryCounter:
    def __init__(self,n=0):
        self.slots = [initial(i==n,table_at(i)) for i in range(n+1)]

    def validate(self,n):
        assert 0<=n<len(self.slots)
        for i,state in enumerate(self.slots):
            assert state == initial(i==n,table_at(i))

    def run(self,op):
        # The track knows only the slot, outgoing port and physical slot state.
        # The mathematical reference counter is confined to the external tests.
        slot,entry = 0,{"I":0,"D":2}[op]
        calls=0
        while True:
            if slot==len(self.slots):
                assert entry == 1
                self.slots.append(initial(0,table_at(slot)))
            out,path = trace(self.slots[slot],table_at(slot),entry)
            calls += len(path)
            if out=="M0": slot,entry=slot+1,0
            elif out=="M1": slot,entry=slot+1,2
            elif out=="H0": slot,entry=slot+1,1
            elif out=="H1" and slot: slot,entry=slot-1,1
            elif out=="H1": slot,entry=0,21
            elif out in ("E","ZERO"): return out,calls
            else: raise AssertionError(out)

def test_word(n,word):
    hardware=UnaryCounter(n)
    hardware.validate(n)
    stats=Counter()
    for op in word:
        reply,calls=hardware.run(op)
        dec = op=="D"
        expected = "ZERO" if dec and n==0 else "E"
        before=n
        n = max(n-1,0) if dec else n+1
        assert reply==expected,(word,before,reply)
        assert calls==10*before+6+(22 if n==0 else 18)
        hardware.validate(n)
        stats[reply]+=1
        stats["switch calls"]+=calls
        stats["commands"]+=1
    return stats

def main():
    check_flags()
    total=Counter()
    for n in range(5):
        for length in range(10):
            for word in product("ID",repeat=length):
                total.update(test_word(n,word))
                total["words"]+=1
    print("Exhaustive short words, lengths 0 to 9, initial values 0 to 4:",dict(total))
    print("Long excursion:",dict(test_word(0,"I"*128+"D"*131+"ID"*32)))

if __name__=="__main__": main()
