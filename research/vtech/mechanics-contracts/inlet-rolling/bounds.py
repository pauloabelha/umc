from fractions import Fraction as F
import json
from pathlib import Path
p=Path(__file__).parent
prev=json.loads((p.parent/'inlet-capture/exact-envelope.json').read_text())
s0,s1=map(F,prev['sqrt170'])
assert s0*s0<170<s1*s1
mu_req=F(2,91)
assert F(1,10)>mu_req>0
# From free-flight v=gt and instant rolling impulse: vt'=(5/7)*v/sqrt170.
# z-component multiplies by cos(theta)=13/sqrt170.
c=F(5*13,7*170);v0lo=c*F('147.15');v0hi=c*F('264.87')
az=c*9810
assert 8<v0lo<=v0hi<15 and 535<az<536
# Relative z travel 44..46 mm. Compare endpoints monotonically.
t0,t1=F('.378'),F('.401')
assert 15*t0+536*t0*t0/2<44
assert 8*t1+535*t1*t1/2>46
# Total flight + roll time strictly 393..428 ms.
assert F('.015')+t0==F('.393') and F('.027')+t1==F('.428')
# Energy gives final vz^2 = vz0^2 + 2 az d. Conservative envelope
# and tangential speed/spin via cos(theta).
vz2lo=8**2+2*535*44;vz2hi=15**2+2*536*46
assert 217**2<vz2lo and vz2hi<223**2
assert 217*s0/13>217 and 223*s1/13<224
assert 217/F('11.1')>19.5 and 224/F('10.9')<20.6
# Throughout, center y from plane equation, z=4..50. Use prior max Y
# and minimum end plane value to enclose y in [67,71].
ylo=F('55.5')+(F('10.9')+2)*s0/13+(F('32.5')-50)/13
yhi=F('55.5')+(F('11.1')+2)*s1/13+(F('32.5')-4)/13
assert 67<ylo<=yhi<71
# floor tangent coordinate range, floor half-length >32.596;
# other solids still separated in z because max sphere z=61.1<63.
qlo=(-(71-F('55.5'))+13*(4-F('32.5')))/s0
qhi=(-(67-F('55.5'))+13*(50-F('32.5')))/s0
assert -30<qlo<=qhi<17
assert F(50)+F('11.1')<63
assert F(86)-F('11.1')>73 and F(94)+F('11.1')<107
out={'scope':'ideal single contact then exact rolling under explicit assumptions; no real hardware','effective_mu_nominal':'1/10','mu_required':str(mu_req),'z_accel_mm_s2':str(az),'initial_z_speed_mm_s':[str(v0lo),str(v0hi)],'roll_time_s':['0.378','0.401'],'launch_time_s':['0.393','0.428'],'target_tangent_speed_mm_s':[217,224],'target_spin_rad_s':['19.5','20.6'],'target_actual_port':False,'min_remaining_z_margin_mm':'1.9','negative_mu_zero':True}
(p/'bounds.json').write_text(json.dumps(out,indent=2)+'\n')
print(json.dumps(out,indent=2))
