"""Independent numerical receipt and threshold replay. No integration here."""
import json,math
from pathlib import Path
p=Path(__file__).parent;a=json.loads((p/'comparison.json').read_text())
r=a['rows'];assert len(r)==42 and len({(x['case']['x'],x['case']['y'],x['case']['z'],x['case']['r'],x['case']['pose']) for x in r})==42
assert a['coefficient']=={'ball':0,'floor':0.2,'combine':'Average','restitution':0}
s=math.sqrt(170);az=5*9810*13/(7*170)
for x in r:
 c=x['case'];o=x['observed']
 h=55.5+(c['r']+2)*s/13+(32.5-c['z'])/13
 f=math.sqrt(2*(c['y']-h)/9810);vz0=5*9810*f*13/(7*170)
 t=(math.sqrt(vz0*vz0+2*az*(50-c['z']))-vz0)/az
 pred={'elapsed':f+t,'vt':(vz0+az*t)*s/13}
 assert all(math.isclose(pred[k],x['predicted'][k]) for k in pred)
 vt=(-o['velocity'][1]+13*o['velocity'][2])*1000/s
 err={'timeMs':abs(o['time']-pred['elapsed'])*1000,'tangentMmS':abs(vt-pred['vt']),'slipMmS':abs(vt-c['r']*o['spin'][0]),'normalMm':abs((13*(o['position'][1]*1000-55.5)+(o['position'][2]*1000-32.5))/s-(c['r']+2))}
 assert all(math.isclose(err[k],x['errors'][k],abs_tol=1e-10) for k in err)
 assert x['crossed'] and o['position'][2]>=.05 and x['pass']==all(err[k]<=v for k,v in dict(timeMs=2,tangentMmS=5,slipMmS=5,normalMm=.2).items())
 assert x['pass']
print('42/42 within frozen errors; independent prediction and threshold replay passed')
