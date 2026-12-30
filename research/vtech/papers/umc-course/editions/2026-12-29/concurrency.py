"""Admission and scheduling caveats, checked against the actual component model."""
import json
import subprocess
from layout import *
from component_records import plates, outlet_cell


def merge_order(b):
    r=json.loads(subprocess.check_output(['node','audit-merge-order-dec30.mjs'],cwd=LAB))
    a,c=r['results']
    assert a['pose']==c['pose']==0
    assert a['exits']=={'left':['M2'],'right':['M1']}
    assert c['exits']=={'left':['M1'],'right':['M2']}
    assert r['checked']==8
    assert r['rejection']=='Explicit arrival schedule required at A'
    b.h('Component · Merge followed by a Bit')
    b.p('Connect Merge J to Bit A. There are two physical inlets, left-in and right-in, and two outlets, left and right. For a single arriving marble, the result depends only on A, never on the inlet.')
    b.block(plates(r,'abstract'))
    b.note('Composition and interface',
           '<b>Composite.</b> J (Merge), A (Bit).<br/><b>Inlets:</b> left-in, right-in. <b>Outlets:</b> left, right.<br/><b>State:</b> the pose of A at readiness, plus any marbles in transit during a request.')
    b.h('Transition function')
    rows=[]
    assert len(r['serial'])==8
    for i in range(0,len(r['serial']),2):
        a,c=r['serial'][i:i+2]
        assert a['before']==c['before'] and a['after']==c['after']
        assert a['arrivals'][0][0]==c['arrivals'][0][0] and a['exits'][0][0]==c['exits'][0][0]
        assert [a['arrivals'][0][1],c['arrivals'][0][1]]==['B','C']
        assert [a['exits'][0][1],c['exits'][0][1]]==['B','C']
        port=a['arrivals'][0][0]
        rows.append(['M' if port==p else '' for p in r['inputs']]+
                     [a['before'],a['after'],outlet_cell({'exits':[[a['exits'][0][0],'M']]})])
    b.block(transition_grid([
        ('Inlets',[(p,['']) for p in r['inputs']]),
        ('State before',[('A',[''])]),('State after',[('A',[''])]),
        ('Outlets',[('Port : marble',[''])])],rows))
    b.h('Outside the contract: overlapping arrivals')
    b.p('Suppose B enters left-in and C enters right-in before B has left the component. Starting at pose 0, the two possible orders at A give different typed exits. These are traces of an inadmissible overlapping request, not rows of the transition function.')
    rows=[]
    for result in r['mixed']:
        rows.append([' → '.join(result['schedule']),str(result['pose']),
            outlet_cell({'exits':[[port,t] for port,types in result['exits'].items() for t in types]})])
    b.block(table(['Order at A','Final pose','Observed outlets'],rows,[1.4,1,2.6],rh=24,mono=[1]))
    b.p('Both orders restore A to pose 0 but send B and C to different outlets. Same-type marbles are fungible: swapping them is unobservable in the component contract. All four material assignments were checked. Without an explicit schedule the interpreter rejects this overlapping request. Physical jamming is separately possible.')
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
