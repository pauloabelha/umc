"""Replay archived nominal trajectories; no simulator update, fit, or resets.

Leave one whole trajectory out. Freeze the training maxima of adverse
single-step ledger change, negative slip and seam duration. Compare the
held-out trajectory to those thresholds, recording every violation.
This is an empirical falsification test, not independent hardware tests
or statistical confidence bounds.
"""
import gzip, hashlib, json
from fractions import Fraction as Q
from pathlib import Path
P = Path(__file__).resolve().parent
R = P.parent / "seam-receipt.json.gz"
assert __debug__
raw = R.read_bytes()
assert hashlib.sha256(raw).hexdigest() == "982e40ffec46e405aa7ac46d0ddac7d05b440b180d8b795b3c8a6fb863b7c5b1"
rows = json.loads(gzip.decompress(raw), parse_float=Q)["rows"]
assert len(rows) == 20 and sum(len(r["records"]) for r in rows) == 37692

def characterize(r):
    sign = -1 if r["pose"] == "left" else 1
    cut = next(z["k"] for z in r["records"] if sign*z["p"][0] >= (Q(-32,1000) if sign<0 else Q(148,1000)))
    guard = next(z["k"] for z in r["records"] if sign*z["p"][0] >= (Q(13,1000) if sign<0 else Q(193,1000)))
    seg = r["records"][cut:guard+1]
    assert [z["k"] for z in seg] == list(range(cut,guard+1))
    v = [sign*z["v"][0] for z in seg]
    u = [-sign*Q(11,1000)*z["spin"][2] for z in seg]
    p = [5*a+2*b for a,b in zip(v,u)]
    slip = [a-b for a,b in zip(v,u)]
    assert all(a*7 == b+2*c for a,b,c in zip(v,p,slip))
    return dict(hz=r["hz"],x=r["x"],pose=r["pose"],steps=len(seg)-1,
        p=p,slip=slip,v=v,adverse=[max(Q(0),a-b) for a,b in zip(p,p[1:])],
        adverseV=[max(Q(0),a-b) for a,b in zip(v,v[1:])])

runs = [characterize(r) for r in rows]
assert sum(r["steps"] for r in runs)==2441
out=[]
for i, r in enumerate(runs):
    training = runs[:i]+runs[i+1:]
    c = max(max(t["adverse"]) for t in training)
    cv = max(max(t["adverseV"]) for t in training)
    s = max(Q(0),max(-min(t["slip"]) for t in training))
    n = max(t["steps"] for t in training)
    # Positivity margin evaluated on measured cut input.
    lower = (r["p"][0]-n*c-2*s)/7
    direct = r["v"][0]-n*cv
    # Secondary diagnostic, after the per-step screen: total adverse
    # variation over an entire seam visit, not a pointwise error law.
    total = max(sum(t["adverse"]) for t in training)
    totalV = max(sum(t["adverseV"]) for t in training)
    whole_lower = (r["p"][0]-total-2*s)/7
    whole_direct = r["v"][0]-totalV
    failures = dict(step=sum(a>c for a in r["adverse"]),
        slip=sum(x < -s for x in r["slip"]), length=int(r["steps"]>n),
        directStep=sum(a>cv for a in r["adverseV"]),
        total=int(sum(r["adverse"])>total), totalV=int(sum(r["adverseV"])>totalV))
    out.append(dict(hz=r["hz"],x=float(r["x"]),pose=r["pose"],
        steps=r["steps"],trainSteps=n,trainLedgerAdverse=float(c),
        trainTranslationAdverse=float(cv),trainNegativeSlip=float(s),
        trainLedgerLowerMps=float(lower),trainDirectLowerMps=float(direct),
        trainWholeLedgerBudget=float(total),trainWholeDirectBudget=float(totalV),
        trainWholeLedgerLowerMps=float(whole_lower),trainWholeDirectLowerMps=float(whole_direct),
        observedMinMps=float(min(r["v"])),violations=failures))
checks = {k:sum(r["violations"][k] for r in out) for k in out[0]["violations"]}
# Independent exact algebra with signed offsets, impulses and p,h states.
points=0
for radius in range(1,6):
    for x in range(-radius,radius+1):
        for y in range(-radius,radius+1):
            if x*x+y*y>radius*radius: continue
            for jx in range(-5,6):
                for jy in range(-5,6):
                    before=radius*3-7
                    after=radius*(3+jx)-(7+x*jy-y*jx)
                    d=after-before
                    assert d==(radius+y)*jx-x*jy
                    assert abs(d)<=abs(radius+y)*abs(jx)+abs(x)*abs(jy)
                    if x==0 and y==-radius: assert d==0
                    points+=1
print(json.dumps(dict(scope="Nominal numerical trajectories only; maxima learned from other model runs do not establish a physical contract",
    receiptSha256=hashlib.sha256(raw).hexdigest(),runs=len(runs),seamSteps=sum(r["steps"] for r in runs),
    exactSyntheticPointImpulses=points,heldOutViolations=checks,
    heldOutLedgerBoundsPositive=sum(r["trainLedgerLowerMps"]>0 for r in out),
    heldOutDirectBoundsPositive=sum(r["trainDirectLowerMps"]>0 for r in out),
    heldOutLedgerAllAssumptionsPass=sum(all(r["violations"][k]==0 for k in ("step","slip","length")) for r in out),
    heldOutWholeLedgerBoundsPositive=sum(r["trainWholeLedgerLowerMps"]>0 for r in out),
    heldOutWholeDirectBoundsPositive=sum(r["trainWholeDirectLowerMps"]>0 for r in out),
    heldOutWholeLedgerAllAssumptionsPass=sum(all(r["violations"][k]==0 for k in ("total","slip")) for r in out),
    rows=out),indent=2))
