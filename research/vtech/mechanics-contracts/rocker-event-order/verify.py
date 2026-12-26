"""Replay first-occurrence projections of the 72 archived solver histories."""
import collections,gzip,hashlib,json
from pathlib import Path
p=Path(__file__).parent
# Independent executable rendition of the small Lean automaton.
transitions={
    ('entry','divider'):'afterDivider',
    ('afterDivider','departure'):'afterDeparture',
    ('afterDivider','board'):'afterBoard',
    ('afterDivider','departureAndBoard'):'afterBoth',
    ('afterDeparture','board'):'afterBoth',
    ('afterBoard','departure'):'afterBoth',
    ('afterBoth','zero'):'afterZero',
    ('afterZero','exit'):'afterExit',
    ('afterExit','ready'):'complete'}
def run(events):
    phase='entry'
    for event in events:
        phase=transitions.get((phase,event))
        if phase is None:return None
    return phase
def exit_valid(case,event,angle):
    # Source outlet labels are detector identities, not the new pose bit.
    target=.4 if case['pose']=='left' else -.4
    return bool(event and event['status']=='exited' and event['output']==case['pose'] and abs(angle-target)<=.01)
sources={960:p.parent/'rocker-impulse/impulses.json.gz',**{
    n:p.parent/f'timestep-sensitivity/impulses-{n}.json.gz' for n in [480,1920,3840]}}
orders=collections.Counter(); details=[]; rejected=collections.Counter(); hashes={}
for n,path in sources.items():
    raw=gzip.decompress(path.read_bytes());hashes[str(n)]=hashlib.sha256(raw).hexdigest()
    for row in json.loads(raw)['rows']:
        rs=row['records'];c=row['case'];initial=-.4 if c['pose']=='left' else .4
        def positive(a):
            return [(m,q) for m in a['manifolds'] for q in m['contacts'] if q['normalImpulse']>0]
        divider=next(a['k'] for a in rs if positive(a))
        assert all(m['piece']['pieceIndex']==1 for m,q in positive(next(a for a in rs if a['k']==divider)))
        board=next(a['k'] for a in rs if any(m['piece']['pieceIndex']==0 for m,q in positive(a)))
        departure=next(a['k'] for a in rs if abs(a['angle']-initial)>.01)
        zero=next(a['k'] for a in rs if initial*a['angle']<=0)
        exit_tick=rs[-1]['k']
        assert (divider,board,departure,zero)==(row['firstPositive'],row['firstBoard'],row['departure'],row['zero'])
        assert abs(row['event']['time']-exit_tick/n)<1e-9 and exit_valid(c,row['event'],rs[-1]['angle'])
        assert divider<min(board,departure) and max(board,departure)<zero<exit_tick
        middle=['departure','board'] if departure<board else ['board','departure'] if board<departure else ['departureAndBoard']
        events=['divider',*middle,'zero','exit']
        orders[tuple(events)]+=1
        assert run(events)=='afterExit'
        # Readiness is intentionally not present. A fabricated ready suffix
        # would pass the grammar, which is why event authenticity is separate.
        assert run(events)!= 'complete'
        assert run(events+['ready'])=='complete' # synthetic unit test ONLY
        # Each deletion/repetition of *any* genuine event must be rejected
        # as a complete receipt, even if a readiness label is supplied.
        for i in range(len(events)):
            assert run(events[:i]+events[i+1:]+['ready'])!='complete';rejected['omitted']+=1
            assert run(events[:i]+[events[i]]+events[i:]+['ready'])!='complete';rejected['repeated']+=1
        assert run(['zero',*events,'ready'])!='complete';rejected['premature_zero']+=1
        assert run([*events[:-1],'ready','exit'])!='complete';rejected['premature_ready']+=1
        wrong=dict(row['event'],output='right' if c['pose']=='left' else 'left')
        assert not exit_valid(c,wrong,rs[-1]['angle']);rejected['wrong_outlet']+=1
        assert not exit_valid(c,row['event'],initial);rejected['wrong_pose']+=1
        details.append(dict(resolution=n,case=c,events=events,
            ticks=dict(divider=divider,departure=departure,board=board,zero=zero,exit=exit_tick),
            endPhase=run(events),readiness_observed=False))
assert len(details)==72
summary=dict(rawSHA256=hashes,visits=len(details),orders={','.join(k):v for k,v in orders.items()},
    rejected_corruptions=dict(rejected),complete_actual=0,exit_prefixes=72,readiness_unknown=72,rows=details)
(p/'summary.json').write_text(json.dumps(summary,indent=2)+'\n')
print(json.dumps({k:v for k,v in summary.items() if k!='rows'},indent=2))
