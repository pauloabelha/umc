import json
from fractions import Fraction as F
from pathlib import Path
p=Path(__file__).parent
prev=json.loads((p.parent/'edge-separation/bounds.json').read_text())
ylo,yhi=map(F,prev['separation_center_y_mm']);zlo,zhi=map(F,prev['separation_center_z_mm'])
vylo,vyhi=map(F,prev['downward_velocity_magnitude_mm_s']);vzlo,vzhi=map(F,prev['forward_velocity_mm_s'])
g=F(9810);rmax=F('11.1')
def ymin(t):return ylo-vyhi*t-g*t*t/2
def ymax(t):return yhi-vylo*t-g*t*t/2
def zmin(t):return zlo+vzlo*t
def zmax(t):return zhi+vzhi*t
lo,hi=F('.005'),F('.079')
assert ymin(lo)-rmax>F('50.8') # all rotor poses
assert ymax(hi)<25 and ylo>25
assert zmin(0)>68 and zmax(hi)<112
assert zmax(hi)+rmax<113
assert 86-rmax>73 and 94+rmax<107
# If no contact occurred before y=25, the ball center enters board for
# every allowed hinge pose; local y magnitude <=4*.4<2, x magnitude <=4.
assert 4*F('.4')<2 and 4<45
assert 25-rmax>3 # lower exit floors clear until that crossing
# Front cheek box y<=48,z<=67. y decreases, z increases;
# the separately minimized squared coordinate gaps bound distance on
# each closed interval. 100 us partition fixed in protocol.
step=F(1,10000);n=int(hi/step)
assert n*step==hi
bounds=[]
for i in range(n):
    a,b=i*step,(i+1)*step
    d2=max(ymin(b)-48,F(0))**2+max(zmin(a)-67,F(0))**2
    bounds.append(d2)
worst=min(bounds);idx=bounds.index(worst)
assert worst>rmax*rmax, (idx,str(worst),str(rmax*rmax))
out={'scope':'ideal first rocker contact; no impact or logical transition proof','flight_time_s':['0.005','0.079'],'front_cheek_partition_count':n,'partition_step_s':str(step),'minimum_squared_clearance_mm2':str(worst),'minimum_cell_index':idx,'sphere_radius_squared_max_mm2':str(rmax*rmax),'z_center_if_no_contact_mm':[str(zmin(0)),str(zmax(hi))]}
(p/'bounds.json').write_text(json.dumps(out,indent=2)+'\n')
print(out)
