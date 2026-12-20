"""Independent static and register-watermark audit (no global program table)."""
import json
import re
from pathlib import Path

source = Path(__file__).resolve().parents[1] / "fraction-trial-lean" / "Polygame.lean"
table_text = source.read_text().split("def table", 1)[1].split("def value", 1)[0]
TABLE = [tuple(map(int, m)) for m in re.findall(r"\bf (\d+) (\d+)", table_text)]
assert len(TABLE) == 24 and TABLE[14:16] == [(37,31),(37,31)]

def sizes(table, wa, wb):
    p = sum(x for x, _ in table)
    q = sum(y for _, y in table)
    labels = len(table) + 1 + 3*(p+q) + 9*len(table)
    code = 3*labels
    leaves = 32*code + 12 + 2*(wa+wb)
    connectors = 4*code + 8
    return dict(sum_p=p,sum_q=q,labels=labels,cm2_instructions=code,
                leaves=leaves,connectors=connectors,wire_rows=3*leaves+connectors,
                leaves_before_payload_limbs=32*code+12)

def attempt(x, p, q):
    # Preserved by FractionLayout: product first, then division, with
    # exact reconstruction and rollback only when the remainder is nonzero.
    z = x*p
    y, r = divmod(z,q)
    # CM2Lower.block.inc temporarily increments twice; .wire uses inc A
    # followed by dec A, and the zero .dec block temporarily uses 1.
    peak_a, peak_b = max(x,y)+1, z+1
    # 2 ready, 2 terminal; transfer x positive decs, z incs, one zero
    # dec, one wire; divide z positive decs, y incs, one zero dec, one wire.
    ticks = x+4*z+3*y+14
    if r:
        ticks += y+4*z+3*x+10
    return dict(quotient=y,remainder=r,peak_A=peak_a,peak_B=peak_b,instructions=ticks)

def literal_trial(x,p,q):
    """Slow local independent cross-check; apply each actual target instruction.
    Control labels resolve only the local itinerary, not a global table."""
    r = [x,0]
    maxima = r[:]
    ticks = 0
    def primitive(reg, add):
        nonlocal ticks
        ticks += 1
        if add: r[reg] += 1
        elif r[reg]: r[reg] -= 1
        else: return False
        maxima[reg] = max(maxima[reg],r[reg])
        return True
    def transfer(k, start_bumps=0):
        while True:
            while start_bumps:
                inc(1)
                start_bumps -= 1
            if not dec(0): break
            start_bumps = k
        wire()
    def divide(k):
        count = 0
        while dec(1):
            count += 1
            if count == k:
                inc(0)
                count = 0
        wire()
        return count
    def inc(reg):
        primitive(reg,True)
        primitive(reg,True)
        assert primitive(reg,False)
    def dec(reg):
        if primitive(reg,False): return True
        primitive(reg,True)
        assert primitive(reg,False)
        return False
    def wire():
        primitive(0,True)
        assert primitive(0,False)
    wire()
    transfer(p)
    rem = divide(q)
    y = r[0]
    if rem:
        transfer(q,rem)
        assert divide(p) == 0
        assert r == [x,0]
    else:
        assert r == [y,0]
    wire()
    return dict(quotient=y,remainder=rem,peak_A=maxima[0],peak_B=maxima[1],instructions=ticks)

def execution(x):
    sources, attempts = [x], []
    for _ in range(1000):  # frozen read-only observer; not a claim about other inputs
        for index,(p,q) in enumerate(TABLE):
            a = attempt(x,p,q)
            attempts.append(dict(source=x,index=index,p=p,q=q,**a))
            if not a["remainder"]:
                x = a["quotient"]
                sources.append(x)
                break
        else:
            break
    else:
        raise AssertionError("reference observer limit")
    assert x == 2
    a,b = [max(attempts,key=lambda a: a["peak_"+bank]) for bank in ("A","B")]
    wa,wb = a["peak_A"].bit_length(), b["peak_B"].bit_length()
    return dict(source_path=sources,attempts=len(attempts),cm2_target_steps=2+sum(a["instructions"] for a in attempts),
                minimum_no_overflow_widths=[wa,wb],witness_A=a,witness_B=b,sizes=sizes(TABLE,wa,wb))

checked = 0
for x in range(1,16):
    for p in range(1,11):
        for q in range(1,11):
            assert attempt(x,p,q) == literal_trial(x,p,q),(x,p,q)
            checked += 1
for p,q in TABLE:
    for x in range(1,4):
        assert attempt(x,p,q) == literal_trial(x,p,q),(x,p,q)
        checked += 1

half = sizes([(1,2)],1,1)
assert half["labels"] == 20 and half["cm2_instructions"] == 60
catalogue = execution(154)
section10 = execution(10350)
assert catalogue["minimum_no_overflow_widths"] == [15,23]
assert catalogue["sizes"]["wire_rows"] == 7122272
print(json.dumps(dict(literal_local_crosschecks=checked,catalogue_77_zero=catalogue,
    section10_empty_for_comparison=section10,half_static_crosscheck=half),indent=2))
