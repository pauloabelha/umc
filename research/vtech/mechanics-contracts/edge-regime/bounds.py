from fractions import Fraction as F
from pathlib import Path
import json
p=Path(__file__).parent
g=F(9810);r0,r1=F('10.9'),F('11.1');v0,v1=F(253),F(260)
# Cosines rounded outwards by exact square comparison.
cos0=(F('0.9970'),F('0.9971'))
cos1=(F('0.9949'),F('0.9950'))
cos2=(F('0.9797'),F('0.9799'))
assert cos0[0]**2 < F(169,170) < cos0[1]**2
assert cos1[0]**2 < F(99,100) < cos1[1]**2
assert cos2[0]**2 < F(24,25) < cos2[1]**2
u0,u1=v0*v0/r1,v1*v1/r0
# N/m=g*cos(theta)-u; u=v^2/r=u_lip+(10/7)g*(cos0-cos)
def normal(c):
    return (F(17,7)*g*c[0]-u1-F(10,7)*g*cos0[1],
            F(17,7)*g*c[1]-u0-F(10,7)*g*cos0[0])
n0=(g*cos0[0]-u1,g*cos0[1]-u0)
n1,n2=normal(cos1),normal(cos2)
# sin(theta0)<.077, sin(theta0)<.1. Monotone normal decreases.
assert F(1,170)<F('.077')**2
assert n0[0]>F(3500) and n1[0]>F(3500)
assert n2[0]>F(3100) and n2[1]<F(3700)
assert F(2,7)*g*F('.1') < F('.1')*n1[0]
assert F(2,7)*g*F('.2') > F('.1')*n2[1]
assert n2[0]>0
out={'u_lip_mm_s2':[str(u0),str(u1)], 'normal_acceleration_mm_s2':{k:[str(x) for x in v] for k,v in [('lip',n0),('sin0.1',n1),('sin0.2',n2)]},'scope':'ideal isolated edge, rolling until static cone fails'}
(p/'bounds.json').write_text(json.dumps(out,indent=2)+'\n')
print(out)
