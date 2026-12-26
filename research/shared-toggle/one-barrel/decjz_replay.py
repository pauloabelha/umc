"""Independent execution of static ideal room wiring, not physical proof.
Index 0 denotes high bit, so width-1 is the least significant room, as in Lean.
"""
def wires(w, feedback=False, broken=False):
    table={}
    for i in range(w):
        table[i,0]=(i-1,'S') if i else (0,'T')
        table[i,1]=(w-1,'S') if feedback else 'Continue'
        table[i,2]=(i+1,'T') if i+1<w else 'Was zero'
    if broken:table[0,2]='Was zero'
    return table

def run(w,start,feedback=False,broken=False):
    store=[(start>>(w-1-i))&1 for i in range(w)]
    def value():return sum(b<<(w-i-1) for i,b in enumerate(store))
    table=wires(w,feedback,broken); pos=(w-1,'S'); seen=set(); events=[]; outputs=[]
    while isinstance(pos,tuple):
        state=(pos,tuple(store))
        assert state not in seen, ('loop',state)
        seen.add(state)
        i,port=pos; old=store[i]; store[i]=1-old
        outlet=old if port=='S' else 2
        pos=table[i,outlet]
        events.append((port+str(w-i-1),outlet,''.join(map(str,store)),str(pos)))
        if feedback and outlet==1 and port=='S':outputs.append(('Continue',value()))
    outputs.append((pos,value()))
    return pos,value(),events,outputs

checked=0
for w in range(1,13):
    for x in range(1<<w):
        out,y,events,_=run(w,x)
        assert (out,y)==(('Continue',x-1) if x else ('Was zero',0))
        visits=(x&-x).bit_length() if x else 2*w
        assert len(events)==visits,(w,x,events)
        checked+=1
print(f'{checked} all-input width 1–12 cases passed, exact room-visit count')
for x in range(4):
    e,y,trace,_=run(2,x)
    print(f'{x:02b}: '+' -> '.join(f'{p}:{s}' for p,o,s,_ in trace)+f' -> {e}; {y:02b}')
e,y,trace,outputs=run(2,3,feedback=True)
assert outputs==[('Continue',2),('Continue',1),('Continue',0),('Was zero',0)] and len(trace)==8
print('feedback loop: 3 -> 2 -> 1 -> 0 -> Was zero; 8 actual room visits')
e,y,trace,_=run(2,0,broken=True)
assert e=='Was zero' and y!=0
print(f'negative control: omitted low restoration; same zero exit but wrong final {y:02b}')
