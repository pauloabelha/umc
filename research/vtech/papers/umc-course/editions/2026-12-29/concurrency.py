"""Admission and scheduling caveats, checked against the actual component model."""
import json
import subprocess
from layout import *
from component_records import plates


def merge_order(b):
    r=json.loads(subprocess.check_output(['node','audit-merge-order-dec30.mjs'],cwd=LAB))
    a,c=r['results']
    assert a['pose']==c['pose']==0
    assert a['exits']=={'left':['M2'],'right':['M1']}
    assert c['exits']=={'left':['M1'],'right':['M2']}
    assert r['checked']==8
    assert r['rejection']=='Explicit arrival schedule required at A'
    b.h('Component · Merge followed by a Bit')
    b.p('A Merge forgets the inlet identity of one arriving marble. If two marbles arrive together, its single outlet must not be assumed to preserve their order. Subject to successful delivery, M1 may leave before M2, or M2 before M1; their materials are irrelevant. A jam is a separate physical failure.')
    b.p('Connect the Merge J to a Bit A initially at pose 0. This is a diagnostic outside the ordinary serialized single-request protocol. Run both possible orders without changing the wiring.')
    b.block(plates(r,'abstract'))
    b.note('Composition and interface',
           '<b>Composite.</b> J (Merge), A (Bit).<br/><b>Inlets:</b> first, second. <b>Outlets:</b> left, right.<br/><b>State:</b> the pose of A, plus marbles still in flight. Here both requests start at pose 0.')
    b.h('Transition function')
    rows=[]
    for result in r['mixed']:
        rows.append(['B','C',' → '.join(result['schedule']),'0',str(result['pose']),
            '; '.join(port+': '+', '.join(result['exits'][port]) for port in ['left','right'])])
    b.block(transition_grid([
        ('Inlets',[('first',['']),('second',['']),('order',[''])]),
        ('State before',[('A',[''])]),('State after',[('A',[''])]),
        ('Outlets',[('Port : marble',[''])])],rows))
    rows=[]
    for result in r['results']:
        for who,old,exit,new in result['rocker']:
            rows.append([' → '.join(result['schedule']),who,old,new,exit])
    b.block(table(['Order','Marble at A','Before','After','Outlet'],rows,[1.4,1,.8,.8,1],rh=22,mono=[1,2,3]))
    b.p('Both orders restore A to pose 0 but send B and C to different outlets. The trace labels M1 and M2 above merely identify individual arrivals. Same-type marbles are fungible: swapping them is unobservable in the component contract. All four material assignments give the same arrival-order routing. A check of final memory alone would miss this difference. The actual interpreter rejects an ambiguous simultaneous arrival at A unless the arrival order is supplied.')
    b.note('Admission contract  /  No overlapping requests',
           'For an ordinary single-marble component, admit a new external request only when the preceding one has reached its designated outlet <i>and</i> the component is ready. A loop instead uses a named return boundary. This is an assumption of the semantic construction, not a consequence of a passive Merge. Serial admission lets composition ignore transport timing only where its contract permits that abstraction.')
    b.p('The barrel introduced later has a different local protocol: it must accept a second marble while retaining the first. The Shared Bit has a resident helper and may contain two moving marbles during one request. The public interface still serializes requests; the internal proof must handle every admissible order. Readiness means the helper and phase state have returned to their required configuration, not merely that the control marble has left.')
    b.sources([('Executed two-order counterexample',SOURCE+'audit-merge-order-dec30.mjs')])


def timing(b):
    b.h('Component · Sorter with delay paths')
    b.p('The sorter sends B and C to different outlets. Adding a short track to one outlet and a long track to the other can impose a relative order, provided the release and traversal times are bounded. The path length by itself does not establish a time bound.')
    # Symbolic specification derived from the actual sorter outlet names.
    # These are not proposed or certified physical track placements.
    from component_records import catalogue
    s=catalogue()['magnetic']
    assert set(s['outputs'])=={'helper','control'}
    record={'id':'delay','inputs':['in'],'outputs':['B out','C out'],
            'parts':[{'id':'X','kind':'Magnetic sorter','leaf':False}],
            'wires':[['delay.in','X.in'],['X.helper','delay.B out'],['X.control','delay.C out']]}
    record['display']={'parts':record['parts'],'routes':[
        {'from':a,'to':z,'direction':'open','path':[] if a=='delay.in' else ['T (symbolic, unplaced)']}
        for a,z in record['wires']]}
    b.block(plates(record,'abstract'))
    b.note('Composition and interface',
           '<b>Composite specification.</b> X (Sorter), two transport paths T. <b>Inlet:</b> in. <b>Outlets:</b> B out, C out.<br/><b>State:</b> no retained logical data; marbles in flight have arrival-time intervals. Both routes remain geometrically unqualified in this construction.')
    b.h('Transition function')
    b.block(transition_grid([('Inlets',[('in',[''])]),('State before',[('No memory',[''])]),
        ('State after',[('No memory',[''])]),('Outlets',[('Port : marble',[''])])],
        [['B','—','—','B out: B'],['C','—','—','C out: C']]))
    b.p('The intervals use the same time origin and include release skew, the sorter and all connected tracks. B is guaranteed to arrive strictly before C exactly when its latest admissible arrival b_max is less than the earliest admissible arrival c_min, if the two intervals describe independently possible times. This inequality is sufficient even when delays are correlated. To align arrivals within a tolerance ε, sufficient conditions are b_max − c_min ≤ ε and c_max − b_min ≤ ε.')
    b.note('Timing is not rendezvous',
           'As an illustrative contract, B arriving in 2–3 time units and C in 5–6 guarantees B first. If B instead may take 2–8, that order is not guaranteed. These are mathematical examples, not measured VTech times. A second barrel releases only after both arrive, irrespective of their relative delay. It enforces a causal order, conditional on eventual delivery and successful discharge, but gives no bound on the time of completion.')
    b.p('The sorter and delay paths could replace some timing-sensitive routing when the bounds and rearm conditions are established. They cannot replace the untimed rendezvous argument in the current universality construction without a new mechanical contract.')
