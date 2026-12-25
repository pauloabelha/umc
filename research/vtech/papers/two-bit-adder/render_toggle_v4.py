"""Render the same source geometry in the gate's LOCAL port coordinate frame.
The original placed b0 is yaw-rotated; this removes camera/port ambiguity.
No geometry, part, state or topology is fabricated."""
import json,numpy as np,matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from mpl_toolkits.mplot3d.art3d import Poly3DCollection
from matplotlib.colors import to_rgb
rows=json.load(open('part-projections.json'))
fig=plt.figure(figsize=(8.8,3.1),facecolor='#F4F3EF')
for i,r in enumerate([rows[-1],rows[0]]):
    ports=r['ports']; L=np.array(ports['left']['position'])/.06; R=np.array(ports['right']['position'])/.06
    x=(R-L)/np.linalg.norm(R-L); up=np.array([0,1,0]); inward=np.cross(x,up)
    origin=(L+R)/2
    def local(v):
        d=np.array([v['x'],v['y'],v['z']])-origin
        return [np.dot(d,x),np.dot(d,inward),np.dot(d,up)]
    faces=[np.array([local(v) for v in f['v']]) for f in r['faces']]
    ax=fig.add_subplot(1,2,i+1,projection='3d')
    allp=np.vstack(faces); mid=(allp.max(0)+allp.min(0))/2; extent=max(np.ptp(allp,axis=0))*.65
    ax.add_collection3d(Poly3DCollection(faces,facecolors=[(*to_rgb(f['color']),.16 if f['color']=='#9b59c7' else 1.) for f in r['faces']],edgecolors='none'))
    for fun,lo,hi in [(ax.set_xlim,mid[0]-extent,mid[0]+extent),(ax.set_ylim,mid[1]-extent,mid[1]+extent),(ax.set_zlim,mid[2]-extent,mid[2]+extent)]:fun(lo,hi)
    ax.set_box_aspect((1,1,1),zoom=1.65); ax.set_proj_type('ortho'); ax.view_init(elev=22,azim=-90); ax.set_axis_off(); ax.set_facecolor('#F4F3EF')
    ax.text(-1.48,0,-.29,'L',color='#355D4F',fontsize=12,fontweight='bold',ha='center')
    ax.text(1.48,0,-.29,'R',color='#355D4F',fontsize=12,fontweight='bold',ha='center')
    ax.text2D(.5,.93,('b = 0 · left end down' if i==0 else 'b = 1 · right end down'),transform=ax.transAxes,ha='center',color='#26453c',fontsize=10.8,fontweight='bold')
    ax.text2D(.5,.04,('next: output 1, b′ = 1' if i==0 else 'next: output 0, b′ = 0'),transform=ax.transAxes,ha='center',color='#B55320',fontsize=10.5,fontweight='bold')
fig.subplots_adjust(left=.01,right=.99,top=.99,bottom=.01,wspace=.02)
fig.savefig('toggle-local-poses-v4.png',dpi=180,facecolor=fig.get_facecolor());plt.close(fig)
