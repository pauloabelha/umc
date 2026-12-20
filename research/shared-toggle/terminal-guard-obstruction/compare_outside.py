"""Post-hoc characterization of three registered collisions; no new acceptance."""
import contextlib, io, json, runpy
with contextlib.redirect_stdout(io.StringIO()):
    d=runpy.run_path('verify.py')
for w,tick,r,n,dt in [((0,0),4,0,0,0),((2,0),159,5,0,1),((3,0,3),950,16,2,0)]:
    t,h,q,_,_=d['encode'](d['rules'],w)
    t={i:s for i,s in t.items() if s!='0'}
    for _ in range(tick):
        h,q=d['step'](t,h,d['TABLE'][t.get(h,'0')][q-1])
    ray=d['rows'][n]
    a,j=dict(ray['nonblank']),ray['head']
    for _ in range(dt):
        j,_=d['step'](a,j,d['TABLE']['0'][1])
    assert q==2 and d['local'](t,h,r)==d['local'](a,j,r)
    diffs={k for k in {i-h for i in t}|{i-j for i in a}
           if t.get(h+k,'0')!=a.get(j+k,'0')}
    def cue(k):
        return None if k is None else [k,a.get(j+k,'0'),t.get(h+k,'0')]
    print(json.dumps(dict(word=w,radius=r,left=cue(max((k for k in diffs if k<0),default=None)),
                          right=cue(min((k for k in diffs if k>0),default=None)))))
