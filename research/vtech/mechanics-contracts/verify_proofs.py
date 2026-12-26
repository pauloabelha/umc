"""Reproducible, explicit theorem index for the staged mechanical bridge.

Each source is a standalone Std-only Lean file. The audit enumerates named
theorems (not generated definitions or all kernel declarations), checks
every one has a print-axioms result, and compares live with archived logs.
This script does not certify physical assumptions or model coverage.
"""
import argparse,hashlib,json,re,subprocess
from pathlib import Path
ROOT=Path(__file__).resolve().parent
SPECS={
 'PortContract.lean':('contract-audit.txt','Conditional contract existence, serial inclusion, nondeterministic serial reuse, finite continuation, deterministic projected traces and bounded time.','No implementation of continuous dynamics, complete actual handoff relation, physical mate, energy budget or concurrent feedback.'),
 'RailEnvelope.lean':('rail-audit.txt','Exact arithmetic for an ideal full-length lossless rail and velocity inclusion.','No measured rail or full port envelope.'),
 'contact-regions/ContactWindow.lean':('contact-regions/lean-audit.txt','Conditional ordering and separation of bounded contact windows.','No proof actual trajectories stay inside those windows.'),
 'inlet-capture/InletCapture.lean':('inlet-capture/lean-audit.txt','Exact first-contact and clearance arithmetic for a nominal release box.','Hand continuous flight model and stock geometry unvalidated.'),
 'inlet-rolling/RollingImpact.lean':('inlet-rolling/lean-audit.txt','Impulse split, friction condition, ideal rolling speed and time bounds.','No contact-law or friction calibration.'),
 'ramp-lip/LipEnvelope.lean':('ramp-lip/lean-audit.txt','Ideal lip bounds and observed counterexample to immediate clearance.','No hybrid transition to post-lip contact.'),
 'edge-regime/EdgeRegime.lean':('edge-regime/lean-audit.txt','Arithmetic of normal force and static friction cone before loss of contact.','No mechanized nonlinear contact trajectories.'),
 'edge-separation/EdgeSeparation.lean':('edge-separation/lean-audit.txt','Ideal sliding departure bounds and clearance arithmetic.','No coupled impacts, real friction or certified flow.'),
 'ballistic-transfer/BallisticTransfer.lean':('ballistic-transfer/lean-audit.txt','790-cell exact clearance and forced-contact enclosure arithmetic.','Continuous proof in prose, no solver or physical validation.'),
 'first-divider-impact/DividerImpact.lean':('first-divider-impact/lean-audit.txt','Incident divider impact moment sign for stated ideal geometry and friction bound.','Net hinge-stop response and later readiness unproved.'),
 'rocker-event-order/RockerEventOrder.lean':('rocker-event-order/lean-audit.txt','Finite first-occurrence language monitor and distinction of exit from completion.','No event authenticity, completeness of physical behaviors or progress.'),
 'lift-phase/LiftEnergy.lean':('lift-phase/lean-audit.txt','Conditional exact energy ledger, finite passive loss budget, nominal gravitational energy and drawdown counterexample.','No derivation of continuous energy balance, measured motor work, calibrated dissipation or phase-complete lift capture.'),
 'rocker-retention/Retention.lean':('rocker-retention/lean-audit.txt','Conditional strict energy barrier and nominal rigid-body arithmetic.','No proof of continuous angle crossing, full ball isolation, physical energy law, measured tolerances, or inlet readiness.'),
 'rocker-isolation/Isolation.lean':('rocker-isolation/lean-audit.txt','Nominal conservative swept slab arithmetic and conditional sphere/rocker separation.','No continuous geometric projection theorem, proof of future outward trajectory, complete fixture clearance or readiness.'),
 'outlet-flight/OutletFlight.lean':('outlet-flight/lean-audit.txt','Conditional whole-fixture projection, outward displacement under ideal ballistic motion and failure of implied receiver admission.','No mechanized continuous hybrid solution, validated free-flight entry, actual catch/transport or next-component readiness.'),
 'receiver-seam/ReceiverSeam.lean':('receiver-seam/lean-audit.txt','Exact projected non-interference guards and nonempty earlier rocker/receiver separation corridors.','No proof of continuous forward invariant, complete energy law, stock-fit, catch or next admission.'),
 'receiver-seam/RailNoReturn.lean':('receiver-seam/rail-no-return-audit.txt','Conditional single-floor friction update preserves outward translation/rolling speed envelope and nonnegative drift.','No validated continuous contact law, exact solver update, wall/compound seam interaction, or stock no-return guarantee.'),
 'receiver-seam/impulse-budget/MomentumBudget.lean':('receiver-seam/impulse-budget/lean-audit.txt','Conditional longitudinal momentum lower bound under conservative cumulative contact and residual budgets.','No proof of impulse completeness, validated residual or progress bound, real seam contact model, or stock qualification.'),
 'barrel-threshold/ThresholdRendezvous.lean':('barrel-threshold/lean-audit.txt','Exact necessary and sufficient interval threshold screen, role-preserving weak finite trace refinement, and accepted-arrival debt.','No actual stock threshold, unique physical admission, dynamic tipping law, complete discharge/return, liveness or validated repeated two-meeting circuit.'),
 'barrel-threshold/seat-torque/SeatTorque.lean':('barrel-threshold/seat-torque/lean-audit.txt','Exact two-seat interval moment threshold iff; pair exchange identity and order-sensitive negative control.','Distinct stable seats, dynamic threshold law, actual geometry, release and rearm not validated. General assignment extremum is proved in prose and tested, not mechanized.'),
 'receiver-seam/rolling-budget/RollingBudget.lean':('receiver-seam/rolling-budget/lean-audit.txt','Exact signed point-impulse rolling ledger, bottom cancellation, off-axis rectangle cost and finite adverse-budget/slip positivity.','No verified contact offsets, impulse completeness, inertia calibration, prospective residual/ slip envelope, physical progress or stock qualification.'),
 'event-time/EventTime.lean':('event-time/lean-audit.txt','Exact robust and possible minimum-gap interval tests, linear-time chain feasibility iff and a counterexample to pairwise composition.','No calibrated detection windows, general concurrent DAG, continuous trajectory, actual reuse or stock qualification.')
}
ALLOWED={'propext','Quot.sound','Classical.choice'}
LINE=re.compile(r"^'([^']+)' (does not depend on any axioms|depends on axioms: \[([^\]]*)\])$")
def parse_audit(out):
    declarations={}
    for line in out.splitlines():
        m=LINE.fullmatch(line)
        if not m:raise ValueError('Unexpected Lean output: '+line)
        name=m[1]; ax=[] if m[3] is None else sorted(x.strip() for x in m[3].split(','))
        if name in declarations or not set(ax)<=ALLOWED:raise ValueError('Duplicate or nonstandard axioms: '+line)
        declarations[name]=ax
    return declarations
def main():
    if not __debug__:raise RuntimeError('Do not disable verification checks with python -O')
    ap=argparse.ArgumentParser()
    ap.add_argument('--lean',default='lean')
    ap.add_argument('--write',action='store_true',help='write deterministic index after verifying all sources')
    opt=ap.parse_args()
    version=subprocess.check_output([opt.lean,'--version'],text=True).strip()
    if 'version 4.24.0,' not in version:raise ValueError(version)
    actual={p.relative_to(ROOT).as_posix() for p in ROOT.rglob('*.lean')}
    if actual!=set(SPECS):raise ValueError(('unindexed or missing modules',actual^set(SPECS)))
    modules=[];all_names=set()
    for src,(audit,scope,limit) in SPECS.items():
        raw=(ROOT/src).read_bytes();s=raw.decode()
        namespaces=re.findall(r'^namespace ([\w.]+)\s*$',s,re.M)
        assert len(namespaces)==1 and re.findall(r'^import (.+)$',s,re.M)==['Std']
        ns=namespaces[0]
        names={ns+'.'+n for n in re.findall(r'^(?:private )?(?:theorem|lemma) ([\w.]+)\b',s,re.M)}
        prints={ns+'.'+n for n in re.findall(r'^#print axioms ([\w.]+)\s*$',s,re.M)}
        assert names==prints and not names&all_names
        # Source scan deliberately limited to declaration/proof keywords.
        # Lean warningAsError excludes sorry/sorryAx; printed axioms audit
        # rules out unintended dependencies even if syntax differs.
        assert not re.search(r'^\s*(?:private )?axiom\s+', re.sub(r'/\-.*?\-/', '',s,flags=re.S),re.M)
        p=subprocess.run([opt.lean,'-DwarningAsError=true',src],cwd=ROOT,check=True,text=True,capture_output=True,timeout=90)
        assert not p.stderr.strip()
        live=parse_audit(p.stdout);previous=parse_audit((ROOT/audit).read_text())
        assert names==set(live) and live==previous
        all_names|=names
        modules.append(dict(source=src,sha256=hashlib.sha256(raw).hexdigest(),audit=audit,
          checked_scope=scope,not_established=limit,declarations=[dict(name=n,axioms=a) for n,a in live.items()]))
        print(f'{src}: {len(live)} named theorems, audit agrees')
    index=dict(lean=version,proof_scope='Standalone named theorems, not integrated lake build or physical certification.',
        theorem_count=len(all_names),axioms=sorted(set(a for m in modules for d in m['declarations'] for a in d['axioms'])),modules=modules)
    result=json.dumps(index,indent=2)+'\n'
    dest=ROOT/'proof-index.json'
    if opt.write:dest.write_text(result)
    elif dest.read_text()!=result:raise ValueError('Stale proof index')
    print('TOTAL',len(all_names),'named theorems in',len(modules),'modules; axioms',index['axioms'])
if __name__=='__main__':main()
