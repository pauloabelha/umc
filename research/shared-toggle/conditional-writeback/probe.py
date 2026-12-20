from bus import bus, link
from kernel import Network
from itertools import product
import json

def compile(word):
    g = Network({}, {})
    mem = [bus(g,f'M{a}',b,2,2) for a,b in enumerate(word)]
    tags = [bus(g,f'T{c}{a}',False,2,3) for c,a in product(range(2),repeat=2)]
    val, (capture, restore) = g.group('V', False, 2)
    link(g,capture,val[0])
    g.join(val[1][0],restore[0])
    link(g,restore,tags[0][0][0][0])
    g.join(val[1][1],tags[0][0][1][0])
    for i,(scans,(arm,clear0,clear1)) in enumerate(tags):
        c,a = divmod(i,2)
        reads,writes = mem[a]
        link(g,arm,reads[c][0])
        g.join(reads[c][1][0],val[0])
        g.join(reads[c][1][1],capture[0])
        for b,(_,outs) in enumerate(scans):
            g.join(outs[0],tags[i+1][0][b][0] if i<3 else 'NO_TAG')
        g.join(scans[0][1][1],writes[c][0])
        link(g,writes[c],clear0[0])
        g.join(scans[1][1][1],clear1[0])
        link(g,clear0,f'caller{c}:old0')
        link(g,clear1,f'caller{c}:old1')
    return g,[t[1][0][0] for t in tags],val[0],capture[1][0]

def inspect(s, trace):
    s=dict(s)
    for site,_,old,_ in trace:
        assert s[site]==old
        s[site]=not s[site]
    return s

rows=[]
schedule=[0,0,3,2,2,1,0,3]
for start in product(range(2),repeat=2):
    g,entries,common,_=compile(start)
    assert len(g.wires)==3*g.count
    state=g.bits
    word=list(start)
    for cmd in schedule:
        c,a=divmod(cmd,2)
        old=word[a]
        exit_,after,tr=g.execute(entries[cmd],state)
        k=next(i for i,row in enumerate(tr) if tuple(row[:2])==common)
        boundary=inspect(state,tr[:k])
        assert {n[:3] for n,s in boundary.items() if n.startswith('T') and s!=state[n]}=={f'T{c}{a}'}
        assert all(boundary[n]==s for n,s in state.items() if n.startswith('M'))
        assert sum(n.startswith('V.') and not n.startswith('V.D.') for n in boundary) == 2
        assert all(b==old for n,b in boundary.items() if n.startswith('V.') and not n.startswith('V.D.'))
        assert all(b==state[n] for n,b in boundary.items() if n.startswith('V.D.'))
        touched={n[:2] for n,*_ in tr[k+1:] if n.startswith('M')}
        assert touched==({f'M{a}'} if not old else set())
        word[a]=1
        assert exit_==f'caller{c}:old{old}' and after==compile(word)[0].bits
        rows.append(dict(start=start,cmd=cmd,old=old,result=exit_,word=list(word),
                         shared_at=k,ticks=len(tr),trace=tr))
        state=after
controls=[]
for bit in (0,1):
    g,entries,_,cut=compile((bit,1))
    del g.wires[cut]
    try:
        exit_,state,_=g.execute(entries[0],g.bits)
    except KeyError as e:
        assert bit and e.args==(cut,)
        controls.append(dict(old=bit,cut=cut,failed=True))
    else:
        assert not bit and exit_=='caller0:old0' and state==compile((1,1))[0].bits
        controls.append(dict(old=bit,cut=cut,failed=False))
print(json.dumps(dict(sites=g.count,wires=g.count*3,rows=rows,controls=controls),separators=(',',':')))
