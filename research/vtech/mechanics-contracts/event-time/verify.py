"""Exact integral clock monitor; saved detection intervals, not physics."""
import collections
import hashlib
import itertools
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

def robust(a, b, gap):
    return a[1] + gap <= b[0]

def possible(a, b, gap):
    return a[0] + gap <= b[1]

def check(prev, events):
    for gap, (lo, hi) in events:
        prev = max(prev + gap, lo)
        if prev > hi:
            return False
    return True

def brute(prev, events):
    for ts in itertools.product(*(range(lo, hi+1) for _, (lo, hi) in events)):
        if all(a+gap <= b for a,b,(gap,_) in zip((prev,*ts),ts,events)):
            return True
    return False

def read(name):
    raw = (ROOT/name).read_bytes()
    return json.loads(raw), hashlib.sha256(raw).hexdigest()

windows = [(lo,hi) for lo in range(5) for hi in range(lo,5)]
pairs = 0
for a,b,g in itertools.product(windows,windows,range(3)):
    outcomes = [x+g<=y for x in range(a[0],a[1]+1) for y in range(b[0],b[1]+1)]
    assert robust(a,b,g)==all(outcomes) and possible(a,b,g)==any(outcomes)
    pairs += 1
chains = 0
for ws in itertools.product(windows,repeat=3):
    for gs in itertools.product(range(3),repeat=3):
        events = list(zip(gs,ws))
        assert check(0,events)==brute(0,events)
        chains += 1
assert possible((2,2),(1,3),1) and possible((1,3),(2,2),1)
assert not check(0,[(0,(2,2)),(1,(1,3)),(1,(2,2))])

words, word_sha = read('rocker-event-order/summary.json')
ready, ready_sha = read('rocker-readiness/readiness-receipt.json')
out = collections.Counter()
margin_bins = collections.Counter()
for r in words['rows']:
    w = {name:(tick-1,tick) for name,tick in r['ticks'].items()}
    # A one-tick minimum gap is stronger than strict real order:
    # exact classification is only for this integral abstraction.
    p = [(0,w['divider']),(1,w['departure']),(1,w['board']),(1,w['zero']),(1,w['exit'])]
    q = [(0,w['divider']),(1,w['board']),(1,w['departure']),(1,w['zero']),(1,w['exit'])]
    a,b = check(0,p),check(0,q)
    out['both_possible' if a and b else 'departure_only' if a else 'board_only' if b else 'neither_strict_chain'] += 1
    for name,seq in [('departure_first',p),('board_first',q)]:
        if all(robust(u[1],v[1],v[0]) for u,v in zip(seq,seq[1:])):
            out['robust_'+name]+=1
    assert not r['readiness_observed']
assert sum(v for k,v in out.items() if not k.startswith('robust'))==72
for row in ready['results']:
    k = row['readyWord'].rfind('0')+1
    assert k>0 and not row['firstExitReady']
    # Relative to observed exit tick. The measured ready suffix begins
    # at an unknown time in [k-1,k] under the diagnostic clock model.
    # Exactly one tick of guard must remain. No actual next arrival.
    for gap in [17,18,23,24]:
        w=(k-1,k); arrival=(gap,gap)
        kind='robust' if robust(w,arrival,1) else 'possible_only' if possible(w,arrival,1) else 'impossible'
        margin_bins[f'{gap}:{kind}']+=1
print(json.dumps(dict(pair_cases=pairs,chain_cases=chains,
    rocker_source_sha256=word_sha, readiness_source_sha256=ready_sha,
    rocker_exit_prefixes=72,rocker_ready_observed=0,
    order_classifications=dict(sorted(out.items())),
    hypothetical_arrival_guard_1_tick=dict(sorted(margin_bins.items())),
    actual_next_arrivals=0,physical_trials=0),indent=2))
