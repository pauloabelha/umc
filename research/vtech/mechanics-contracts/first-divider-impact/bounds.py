from fractions import Fraction as F
from pathlib import Path
import json
p=Path(__file__).parent
# Alternating Taylor brackets for angle 0.4 rad.
a=F(2,5)
sl,sh=F('.389'),F('.390');cl,ch=F('.921'),F('.922')
assert sl<a-a**3/6 and a-a**3/6+a**5/120<sh
assert cl<1-a*a/2+a**4/24-a**6/720 and 1-a*a/2+a**4/24<ch
# at world y=47 -> local X = dx*cos + 22*sin in positive-pose frame.
xmin=22*sl-4*ch;xmax=22*sh+4*ch
ymin=22*cl-4*sh;ymax=22*ch+4*sh
assert xmin>2 and xmax-2<F('10.9')
assert ymin>F('18.7') and ymax<25
# At y=47 hypothetical ball overlaps divider, but throughout y>=47,
# local y>=18.7 > board top+maximum radius, and local x>2.
assert ymin>2+F('11.1')
assert xmin-2>F('2.775') # normal x at contact > .25 (r<=11.1).
# y_clamped to <=25; always >=18.7. Local z stays inside extent.
# For normalized contact normal n, n_x>.25 and n_y<=1.
# Torque of impulse on rotor is J*(q_y*n_x-2*n_y).
normal_arm=F('18.7')/4-2
assert normal_arm>F('2.6') and 2**2+25**2<26**2
# Tangential torque <= mu J * |q| <2.6J, so into-stop sign robust.
assert normal_arm>F('.1')*26
# At 50ms the free path must cross world y=47.
assert 65-127*F('.05')-4905*F('.05')**2<47
out={'scope':'ideal first contact at divider; incident impulse loads current stop, not a bit flip','sin_0.4':[str(sl),str(sh)],'cos_0.4':[str(cl),str(ch)],'local_x_at_y47_mm':[str(xmin),str(xmax)],'local_y_at_y47_mm':[str(ymin),str(ymax)],'minimum_normal_torque_arm_mm':str(normal_arm),'maximum_absolute_friction_torque_arm_mm':'2.6','flight_to_first_divider_s':['0.005','0.050']}
(p/'bounds.json').write_text(json.dumps(out,indent=2)+'\n')
print(out)
