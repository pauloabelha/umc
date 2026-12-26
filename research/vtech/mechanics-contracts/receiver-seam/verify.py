"""Independently reconstruct connected seam observations from frozen ticks."""
import gzip,hashlib,json
from fractions import Fraction as Q
from pathlib import Path
assert __debug__
P=Path(__file__).resolve().parent
def sha(f):return hashlib.sha256(f.read_bytes()).hexdigest()
F=P/'fixture.json';R=P/'seam-receipt.json.gz'
fixture=json.loads(F.read_text(),parse_float=Q)
assert fixture['marble']['radius']==Q(11,1000)
assert len(fixture['connections'])==2
def bound(b):
 x,y,z,w=map(Q,b['rotation']);n=x*x+y*y+z*z+w*w
 row=[1-2*(y*y+z*z)/n,2*(x*y-z*w)/n,2*(x*z+y*w)/n]
 reach=sum(abs(k)*s/2 for k,s in zip(row,b['shape']['size']))
 return ((b['position'][0]-reach)*1000,(b['position'][0]+reach)*1000)
receivers=[b for b in fixture['bodies'] if b['id'].startswith('receiver-')]
assert len(receivers)==6 and all(b['motion']=='fixed' and b['shape']['kind']=='box' for b in receivers)
bounds={b['id']:bound(b) for b in receivers}
for name,(lo,hi) in bounds.items():
 if name.startswith('receiver-left/'):assert hi<=1
 else:assert lo>=179
bare=json.loads((P.parent/'rocker-readiness/readiness-receipt.json').read_text(),parse_float=Q)['results']
data=json.loads(gzip.decompress(R.read_bytes()),parse_float=Q)['rows'];assert len(data)==20
assert {(r['hz'],r['x'],r['pose']) for r in data}=={(h,x,p) for h in [960,1920] for x in [86,88,90,92,94] for p in ['left','right']}
rows=[]
for r in data:
 h,x,left=r['hz'],r['x'],r['pose']=='left'
 side=r['pose'];a=r['records'];assert [k['k'] for k in a]==list(range(len(a)))
 assert all(abs(p-q)<=Q(1,100000000) for p,q in zip(a[0]['p'],[Q(x,1000),Q(73,1000),Q(5,1000)]))
 assert a[0]['v']==[0,0,0]
 def gate_cross(prev,now,side):
  x0,x1=prev['p'][0],now['p'][0]
  return (x0>0>=x1 if side=='left' else x0<Q(18,100)<=x1)
 def receiver_cross(prev,now,side):
  x0,x1=prev['p'][0],now['p'][0]
  return x0>Q(-3,10)>=x1 if side=='left' else x0<Q(48,100)<=x1
 gate=[(now['k'],s) for prev,now in zip(a,a[1:]) for s in ['left','right'] if gate_cross(prev,now,s)]
 recv=[(now['k'],s) for prev,now in zip(a,a[1:]) for s in ['left','right'] if receiver_cross(prev,now,s)]
 assert gate and gate[0]==(r['gateExit']['k'],side)
 assert r['gateExit']['status']=='exited' and r['gateExit']['output']==side
 exit_tick=gate[0][0]; g=a[exit_tick]
 assert 0<g['p'][1]<Q(5,100) and abs(g['p'][2]-Q(9,100))<Q(25,1000)
 assert recv and recv[0]==(r['receiverExit']['k'],side) and r['receiverExit']['inside']
 final=a[-1];assert final['k']==recv[0][0]
 assert 0<=final['p'][1]<=Q(5,100) and abs(final['p'][2]-Q(9,100))<Q(3,100)
 expected=Q(2,5) if left else Q(-2,5)
 assert abs(final['theta']-expected)<=Q(1,100) and final['omega']<=Q(5,100)
 assert r['status']=='passed'
 def contacts(k,prefix,key):
  return sum(c[key] for n,c in k['contact'].items() if n.startswith(prefix))
 receiver='receiver-'+side+'/'
 assert all(contacts(k,'receiver-'+('right' if left else 'left')+'/', 'impulse')==0 for k in a)
 solver=next(k for k in a if contacts(k,receiver,'solver')>0)
 pos=next(k for k in a if contacts(k,receiver,'impulse')>0)
 guard=next(k for k in a if (k['p'][0]<=Q(-13,1000) if left else k['p'][0]>=Q(193,1000)))
 cut=next(k for k in a if (k['p'][0]<=Q(32,1000) if left else k['p'][0]>=Q(148,1000)))
 assert (Q(13,1000)<=cut['p'][0]<=Q(32,1000) if left else Q(148,1000)<=cut['p'][0]<=Q(167,1000))
 assert cut['v'][0]<0 if left else cut['v'][0]>0
 assert Q(35,100)<=abs(cut['theta'])<=Q(401,1000) and cut['theta']*expected>0 and cut['omega']<=6
 last_rocker=max(k['k'] for k in a if contacts(k,'gate/rocker','impulse')>0)
 assert last_rocker<cut['k']<solver['k']<=pos['k']<guard['k']
 # Sampled outward region and no recorded later rocker impulse.
 suffix=a[cut['k']:]
 assert all((k['p'][0]<=Q(32,1000) if left else k['p'][0]>=Q(148,1000)) and contacts(k,'gate/rocker','impulse')==0 for k in suffix)
 # The angular state at the candidate earlier cut is not necessarily ready.
 cut_ready=abs(cut['theta']-expected)<=Q(1,100) and cut['omega']<=Q(5,100)
 bcomp=None
 if h==960:
  b=next(k for k in bare if abs(k['offset']*1000+90-x)<Q(1,100000) and k['init']==side and k['pass']==1)
  bcomp={'sameGateTick':abs(b['firstExitTime']*h-exit_tick)<Q(1,100000),
         'gatePositionDeltaMm':[float(1000*(p-q)) for p,q in zip(g['p'],b['firstExit']['position'])]}
  assert bcomp['sameGateTick']
 rows.append(dict(hz=h,x=x,side=side,gateTick=exit_tick,receiverSolverTick=solver['k'],receiverImpulseTick=pos['k'],wholeFixtureGuardTick=guard['k'],corridorTick=cut['k'],corridorReady=cut_ready,
    corridorAngle=float(cut['theta']),corridorOmega=float(cut['omega']),lastRockerImpulseTick=last_rocker,receiverExitTick=final['k'],beforePublicExit=pos['k']<exit_tick,
    beforeBareGuard=True,corridorToReceiverImpulseMs=float(Q(1000*(pos['k']-cut['k']),h)),lastRockerToReceiverImpulseMs=float(Q(1000*(pos['k']-last_rocker),h)),
    positiveReceiverXmm=float(pos['p'][0]*1000),bareComparison960=bcomp))
pairs={(r['hz'],r['x'],r['side']):r for r in rows}
deltas=[abs(Q(pairs[(960,x,s)]['receiverExitTick'],960)-Q(pairs[(1920,x,s)]['receiverExitTick'],1920)) for x in [86,88,90,92,94] for s in ['left','right']]
out=dict(scope='Nominal connected fixture observed at discrete ticks; no continuous or stock guarantee',fixtureSha256=sha(F),receiptSha256=sha(R),runs=len(rows),passed=len(rows),
    receiverXBoundsMm={n:[float(lo),float(hi)] for n,(lo,hi) in bounds.items()},
    recordedTicks=sum(len(r['records']) for r in data),
    receiverImpulseBeforePublicGateExit=sum(r['beforePublicExit'] for r in rows),
    receiverImpulseBeforeWholeFixtureGuard=len(rows),earlierCorridorSamples=len(rows),
    earlierCorridorAlreadyReady=sum(r['corridorReady'] for r in rows),earlierCorridorEnergyEntry=len(rows),
    laterRockerImpulseRuns=0,
    corridorToReceiverImpulseMs=[min(r['corridorToReceiverImpulseMs'] for r in rows),max(r['corridorToReceiverImpulseMs'] for r in rows)],
    lastRockerToReceiverImpulseMs=[min(r['lastRockerToReceiverImpulseMs'] for r in rows),max(r['lastRockerToReceiverImpulseMs'] for r in rows)],
    maxReceiverExitTimeResolutionDifferenceMs=float(1000*max(deltas)),rows=rows)
print(json.dumps(out,indent=2))
