import json, argparse
from pathlib import Path
p=argparse.ArgumentParser()
p.add_argument('--groups',required=True)
p.add_argument('--fetch',required=True)
p.add_argument('--circuit',required=True)
p.add_argument('--output',default='decd-paths.json')
a=p.parse_args()
groups={g['name']:g for g in json.load(open(a.groups))}
fetch=json.load(open(a.fetch))
graph=json.load(open(a.circuit))
def raw(g):
    return dict(dataBase=g['dataBase'], bankBase=g['bases'][0], count=g['n'],dataExits=g['dataExits'])
def read(g):
    return dict(**raw(g),result0=[c['next'][0] for c in g['callers']], result1=[c['next'][1] for c in g['callers']])
def write(g,b):
    return dict(**raw(g),target=b,returns=[c['next'][0] for c in g['callers']])
def caller(g,p):
    return next(c for c in g['callers'] if c['entry']==p)
paths=[]
for pc in range(16):
    f=fetch[16*pc+5];assert f['op']==5 and f['pc']==pc
    end=graph['entries'][pc+1] if pc<15 else -3
    cur=f['target']
    digits=[]
    for i in range(8):
        r,w0,w1=(groups['D'+str(i)+s] for s in ('R','W0','W1'))
        rc=caller(r,cur)
        c0=caller(w0,rc['next'][1])
        c1=caller(w1,rc['next'][0])
        assert c0['next']==[end]
        digits.append(dict(r=read(r),w0=write(w0,False),w1=write(w1,True),readId=rc['i'],write0Id=c0['i'],write1Id=c1['i']))
        cur=c1['next'][0]
    assert cur==end
    paths.append(dict(fetch=f,finish=end,stages=digits))
Path(a.output).write_text(json.dumps(paths,separators=(',',':')))
print(f'{len(paths)} actual DECD bodies, {sum(len(x["stages"]) for x in paths)} digit stages')
