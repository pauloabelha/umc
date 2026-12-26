from fractions import Fraction as F
import json
from pathlib import Path
p=Path(__file__).parent
prev=json.loads((p.parent/'inlet-capture/exact-envelope.json').read_text());s0,s1=map(F,prev['sqrt170'])
r0,r1=F('10.9'),F('11.1')
z0=65+(r0+2)/s1;z1=65+(r1+2)/s0
y0=53+13*(r0+2)/s1;y1=53+13*(r1+2)/s0
assert F('65.9')<z0<=z1<F('66.1')
assert F('65.8')<y0<=y1<F('66.1')
# lower bound sphere bottom; using correlated radius form sharpens subtraction.
# y-r=53 + 26/s + r*(13/s - 1); slope negative since sqrt170>13.
bottom=53+26/s1+r1*(13/s1-1)
assert bottom>F('54.9')
# Within ideal pose interval abs(theta)<=.4, sin<=.4, cos<=1.
# Rotor board ymax <= 25+45*.4+2=45; divider ymax <=25+25+2*.4=50.8.
assert 25+45*F('.4')+2==45 and 25+25+2*F('.4')==F('50.8')
# cheek top y48; back cheek z113. Out floor y bound
# centre -0.5 + half-size length projected = 1.5 + half-thickness*1 <=3.
assert bottom>F('50.8')>48>3 and z1+r1<113
assert F(86)-r1>73 and F(94)+r1<107
d0=z0-6;d1=z1-4
assert F('59.9')<d0<d1<F('62.1')
t0,t1=F('.445'),F('.468')
assert 15*t0+536*t0*t0/2<F('59.9')
assert 8*t1+535*t1*t1/2>F('62.1')
assert 15+445==460 and 27+468==495
# v_z bounds by energy at lip, then tangent speed.
assert 253**2<8**2+2*535*F('59.9') and 15**2+2*536*F('62.1')<259**2
assert 259*s1/13<260
out={'scope':'conditional nominal model up to top-face lip, no edge departure assumption','center_z_mm':[str(z0),str(z1)],'center_y_mm':[str(y0),str(y1)],'sphere_bottom_min_mm':str(bottom),'rotor_ymax_bound_mm':'50.8','front_cheek_ymax_mm':'48','roll_time_s':['0.445','0.468'],'launch_to_lip_s':['0.460','0.495'],'lip_z_speed_mm_s':[253,259],'lip_tangent_speed_mm_s':[253,260]}
(p/'bounds.json').write_text(json.dumps(out,indent=2)+'\n')
print(json.dumps(out,indent=2))
