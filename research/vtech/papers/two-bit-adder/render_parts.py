import json
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from mpl_toolkits.mplot3d.art3d import Poly3DCollection
from matplotlib.colors import to_rgb
from pathlib import Path
rows=json.load(open('part-projections.json'))
fig=plt.figure(figsize=(10,6.6),facecolor='#F4F3EF')
for i,r in enumerate(rows[:8]):
 ax=fig.add_subplot(2,4,i+1,projection='3d',computed_zorder=False)
 faces=[np.array([[v['x'],v['z'],v['y']] for v in f['v']]) for f in r['faces']]
 allp=np.vstack(faces); mid=(allp.max(0)+allp.min(0))/2; extent=max(np.ptp(allp,axis=0))*.63
 colors=[f['color'] for f in r['faces']]
 mesh=Poly3DCollection(faces,facecolors=colors,edgecolors='none',alpha=1,shade=False)
 ax.add_collection3d(mesh);ax.set_xlim(mid[0]-extent,mid[0]+extent);ax.set_ylim(mid[1]-extent,mid[1]+extent);ax.set_zlim(mid[2]-extent,mid[2]+extent)
 ax.set_box_aspect((1,1,1));ax.set_proj_type('ortho');ax.view_init(elev=27,azim=-62);ax.set_axis_off();ax.set_facecolor('#F4F3EF')
 label=['T-gate · 5','M03 collector · 5','T10 spiral · 5','Straight · 45','B01 support · 56','Curve · 45','M09 wheel · 34','Ramp · 13'][i]
 ax.text2D(.5,.035,label,transform=ax.transAxes,ha='center',va='bottom',color='#26453c',fontsize=11,fontweight='bold')
fig.subplots_adjust(left=.015,right=.985,top=.99,bottom=.01,wspace=.02,hspace=.02)
fig.savefig('part-atlas.png',dpi=180,facecolor=fig.get_facecolor());plt.close(fig)
fig=plt.figure(figsize=(6.8,3.0),facecolor='#F4F3EF')
for i,r in enumerate([rows[0],rows[-1]]):
 ax=fig.add_subplot(1,2,i+1,projection='3d');faces=[np.array([[v['x'],v['z'],v['y']] for v in f['v']]) for f in r['faces']]
 allp=np.vstack(faces);mid=(allp.max(0)+allp.min(0))/2;extent=max(np.ptp(allp,axis=0))*.67
 ax.add_collection3d(Poly3DCollection(faces,facecolors=[(*to_rgb(f['color']), .22 if f['color']=='#9b59c7' else 1.) for f in r['faces']],edgecolors='none'));ax.set_xlim(mid[0]-extent,mid[0]+extent);ax.set_ylim(mid[1]-extent,mid[1]+extent);ax.set_zlim(mid[2]-extent,mid[2]+extent);ax.set_box_aspect((1,1,1));ax.set_proj_type('ortho');ax.view_init(28,-90);ax.set_axis_off();ax.set_facecolor('#F4F3EF')
 ax.text2D(.5,.03,'State '+('0 · left' if i==0 else '1 · right'),transform=ax.transAxes,ha='center',color='#26453c',fontweight='bold')
fig.subplots_adjust(left=.02,right=.98,top=.99,bottom=.01,wspace=.05);fig.savefig('toggle-poses.png',dpi=190,facecolor=fig.get_facecolor())
