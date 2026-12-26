from fractions import Fraction as F
from pathlib import Path
import json
p=Path(__file__).parent
g=F(9810); rlo,rhi=F('10.9'),F('11.1'); vlo,vhi=F(253),F(260)
mu=F(1,10); cslo,cshi=F('.9797'),F('.9950')
# Slipping begins at static-cone equality, for sine in (.1,.2).
q_s_min=F(20,7)*g*F('.1')
q_s_max=F(20,7)*g*F('.2') # smaller rolling normal bound available
assert q_s_min>2800
# Use rolling formula before switch, q decreases; q_lip <= 4016.
q_lip_max=g*F('.9971')-vlo**2/rhi
assert q_lip_max<4100
# While positive q and theta >= theta_s, q'=-3g sin(theta)+.2q<0.
assert -3*g*F('.1')+2*mu*4100<0
# q' >= -3g sin(theta) implies early separation impossible up to c=.9.
q_lower_at_09=q_s_min-3*g*(cshi-F('.9'))
assert q_lower_at_09>0
# u=v²/r at slip onset >= v_lip²/r; for positive q<=4100,
# u' = 2g sin(theta) - .2q >= 2g sin(theta)-820.
# theta difference to c=.8 < .65 rad by upper Taylor bound.
a=F('.65')
assert 1-a*a/2+a**4/24<F('.8')
u_lower_at_08=vlo**2/rhi+2*g*(cslo-F('.8'))-820*a
assert u_lower_at_08>g*F('.8')
# Thus first q=0 has c in (.8,.9), sine in (sqrt(.19),.6).
assert F('.435')**2 < F('.19')
# Geometry: edge at y=53+26/sqrt170, z=65+2/sqrt170.
slo,shi=F('13.0384'),F('13.0385')
assert slo*slo<170<shi*shi
Ylo,Yhi=53+26/shi,53+26/slo
Zlo,Zhi=65+2/shi,65+2/slo
# Through entire edge contact, y-r >= Ylo-.2*rhi; z+r bounded.
clear_bottom=Ylo-F('.2')*rhi
assert clear_bottom>F('50.8') and clear_bottom>48
assert Zhi+F('.6')*rhi+rhi<113
assert 86-rhi>73 and 94+rhi<107
# Positive v across rolling and sliding branch: during sliding
# accel= g sin(theta)-mu*q>=981-410>0.
assert g*F('.1')-mu*4100>0
# v²/r at release = g*c; any prior speed <= release for monotone v.
vsep_lo,vsep_hi=F(292),F(314)
assert vsep_lo**2 < g*rlo*F('.8')
assert vsep_hi**2 > g*rhi*F('.9')
assert F('.077')**2>F(1,170)
# theta_delta >= sin(theta_sep)-sin(theta0) > .435-.077=.358.
# Upper bound theta_delta < .65. Time uses all-trajectory velocities.
tlo=rlo*F('.358')/vsep_hi; thi=rhi*a/vlo
assert tlo>F('.012') and thi<F('.029')
# output position bounds, velocity component magnitudes, spin bounds.
y=(Ylo+rlo*F('.8'),Yhi+rhi*F('.9'))
z=(Zlo+rlo*F('.435'),Zhi+rhi*F('.6'))
vy=(vsep_lo*F('.435'),vsep_hi*F('.6'))
vz=(vsep_lo*F('.8'),vsep_hi*F('.9'))
spin=(vlo/rhi,vsep_hi/rlo)
assert y[0]>F('63.7') and y[1]<65
assert z[0]>F('69.8') and z[1]<72
assert 127<vy[0] and vy[1]<189
assert vz[0]>233 and vz[1]<283
assert spin[0]>22 and spin[1]<29
out={'scope':'ideal isolated Coulomb edge; release is not rocker impact or logical exit','normal_lower_if_cos_0.9_mm_s2':str(q_lower_at_09),'contradiction_u_if_cos_0.8_mm_s2':str(u_lower_at_08),'v_squared_over_r_if_separated_cos_0.8_mm_s2':str(g*F('.8')),'lowest_sphere_bottom_mm':str(clear_bottom),'post_lip_time_s':[str(tlo),str(thi)],'separation_center_y_mm':list(map(str,y)),'separation_center_z_mm':list(map(str,z)),'downward_velocity_magnitude_mm_s':list(map(str,vy)),'forward_velocity_mm_s':list(map(str,vz)),'spin_rad_s':list(map(str,spin))}
(p/'bounds.json').write_text(json.dumps(out,indent=2)+'\n')
print(json.dumps(out,indent=2))
