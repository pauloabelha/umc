"""Exact rational enclosure + separate numerical source correspondence.
The certificate is an analytic free-flight result, not an engine test."""
from fractions import Fraction as F
import json,math
from pathlib import Path
p=Path(__file__).parent
src=json.loads((p/'source-geometry.json').read_text())
# Exact nominal geometry derived from the model literals.
assert src['marble']['position']==[.09,.073,.005]
assert src['marble']['radius']==.011 and src['marble']['mass']==.005
b={v['id']:v for v in src['bodies']}
assert set(b)=={'gate/in-floor','gate/in-wall--1','gate/in-wall-1',
 'gate/front-cheek','gate/back-cheek','gate/out-floor--1','gate/out-floor-1','gate/rocker'}
def near(v,w):
 assert len(v)==len(w) and all(abs(a-c)<1e-12 for a,c in zip(v,w)),(v,w)
def check_box(name,pos,size,q):
 x=b['gate/'+name];assert x['shape']['kind']=='box' and x['motion']=='fixed'
 near(x['position'],pos);near(x['shape']['size'],size);near(x['rotation'],q)
ang=math.atan2(5,65)
check_box('in-floor',[.09,.0555,.0325],[.068,.004,math.hypot(.065,.005)],[math.sin(ang/2),0,0,math.cos(ang/2)])
for side in (-1,1):
 yaw=-side*math.atan2(.015,.065)
 check_box(f'in-wall-{side}',[.09+side*.0265,.073,.0325],[.004,.035,math.hypot(.065,.015)],[0,math.sin(yaw/2),0,math.cos(yaw/2)])
check_box('front-cheek',[.09,.024,.065],[.18,.048,.004],[0,0,0,1])
check_box('back-cheek',[.09,.045,.115],[.18,.09,.004],[0,0,0,1])
for side in (-1,1):
 slope=side*math.atan2(-.003,.042)
 check_box(f'out-floor-{side}',[.09+side*.069,-.0005,.09],[math.hypot(.042,.003),.004,.046],[0,0,math.sin(slope/2),math.cos(slope/2)])
rock=b['gate/rocker'];near(rock['position'],[.09,.025,.09]);near(rock['rotation'],[0,0,0,1]);near(rock['hinge']['axis'],[0,0,1]);near(rock['hinge']['limits'],[-.4,.4]);assert rock['shape']['kind']=='compound'
assert len(rock['shape']['children'])==2
for c,(pos,size) in zip(rock['shape']['children'],[([0,0,0],[.09,.004,.044]),([0,.0125,0],[.004,.025,.044])]):
 near(c['position'],pos);near(c['rotation'],[0,0,0,1]);near(c['shape']['size'],size)
# Exact interval calculations in mm.
S0,S1=F('13.0384'),F('13.0385');assert S0*S0<170<S1*S1
xmin,xmax=F(86),F(94);ymin,ymax=F(72),F(74);zmin,zmax=F(4),F(6);rmin,rmax=F('10.9'),F('11.1')
# outward normal = (0,13,1)/sqrt(170); top offset 2 mm.
# Contact iff signed normal distance equals r+2.
h0=F('55.5')+(rmin+2)*S0/13+(F('32.5')-zmax)/13
h1=F('55.5')+(rmax+2)*S1/13+(F('32.5')-zmin)/13
assert F('70.4')<h0<h1<F('70.9')<ymin
# Every y until first contact lies [70,74]. Local tangent coordinate
# z' = (-(y-55.5)+13(z-32.5))/sqrt(170).
q0=(-(ymax-F('55.5'))+13*(zmin-F('32.5')))/S0
q1=(-(F(70)-F('55.5'))+13*(zmax-F('32.5')))/S1
assert -F(30)<q0<=q1<-F(27)
half_length=F('2.5')*S0
assert -half_length<q0 and q1<half_length
assert max(abs(xmin-90),abs(xmax-90))<34
# Walls have x AABB extent <=2+7.5 mm (half-box x and rotated half-length).
# All other solids are separated in z: front cheek begins at z63;
# rear cheek at113; output floor begins67; rocker z68 independent of
# hinge-angle rotation around global z; nominal fixed hinge center.
left,right=F(73),F(107)
assert xmin-rmax>left and xmax+rmax<right
assert zmax+rmax<63 and zmax+rmax<113 and zmax+rmax<67 and zmax+rmax<68
# Positive bounded exact free-flight duration: 2*fall = g*t².
fall0=ymin-h1; fall1=ymax-h0
assert 2*fall0>9810*F('0.015')**2 and 2*fall1<9810*F('0.027')**2
# sufficient-certificate negatives: geometry or positive-time hypothesis fails.
assert F(84)-rmax<=left
assert F(70)<h0
out={'nominal_correspondence_tolerance_m':1e-12,'domain_mm':{'x':[86,94],'y':[72,74],'z':[4,6],'r':['10.9','11.1']},'sqrt170':[str(S0),str(S1)],'contact_center_y_mm':[str(h0),str(h1)],'local_tangent_mm':[str(q0),str(q1)],'minimum_floor_tangent_half_length_mm':str(half_length),'wall_margin_mm':str(min(xmin-rmax-left,right-(xmax+rmax))),'fall_mm':[str(fall0),str(fall1)],'strict_flight_time_s':['0.015','0.027'],'vertical_speed_mps':['0.14715','0.26487'],'negative_controls':['wider_x_certificate_rejected','below_contact_height_rejected']}
(p/'exact-envelope.json').write_text(json.dumps(out,indent=2)+'\n')
print('source correspondence passed; exact first-contact y interval',float(h0),float(h1),'mm; wall clearance',out['wall_margin_mm'],'mm; time 15..27 ms; all negative certificates rejected')
