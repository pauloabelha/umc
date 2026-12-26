from pathlib import Path
import json,numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from mpl_toolkits.mplot3d.art3d import Poly3DCollection
from mpl_toolkits.mplot3d import proj3d
D=Path(__file__).parent
rows=json.loads((D/'bank-projections.json').read_text())
for name,rs in [('dec',rows[:3]),('inc',rows[3:])]:
 fig=plt.figure(figsize=(8,3.7),facecolor='#F4F3EF')
 ax=fig.add_subplot(111,projection='3d'); allp=[]; centers=[]
 for r in rs:
  faces=[np.array([[v['x'],v['z'],v['y']] for v in f['v']]) for f in r['faces']]
  allp.extend(faces);ax.add_collection3d(Poly3DCollection(faces,facecolors=[f['color'] for f in r['faces']],edgecolors='none'))
  pts=np.vstack(faces);centers.append((r['id'],(pts.min(0)+pts.max(0))/2))
 pts=np.vstack(allp);mid=(pts.min(0)+pts.max(0))/2;ext=max(np.ptp(pts,axis=0))*.57
 for lim,x in [(ax.set_xlim,0),(ax.set_ylim,1),(ax.set_zlim,2)]:lim(mid[x]-ext,mid[x]+ext)
 ax.set_box_aspect((1,1,1));ax.set_proj_type('ortho');ax.view_init(34,-66 if name=='inc' else 114);ax.set_axis_off();ax.set_facecolor('#F4F3EF');fig.subplots_adjust(left=0,right=1,top=1,bottom=0)
 fig.canvas.draw()
 labels=[]
 # Arrow targets are projected centroids of the actual source components.
 for id,p in centers:
  x,y,_=proj3d.proj_transform(*p,ax.get_proj())
  gate=id.startswith(('b','s'));label=id.upper() if gate else ('borrow' if name=='dec' else 'carry')
  off=(0,38 if gate else -40)
  labels.append(ax.annotate(label,(x,y),xytext=off,textcoords='offset points',ha='center',va='center',fontsize=10,fontweight='bold',color='#23382F',arrowprops=dict(arrowstyle='-|>',color='#355D4F' if gate else '#B55320',lw=1.4),bbox=dict(boxstyle='round,pad=.25',fc='#FAFAF8',ec='none')))
 fig.canvas.draw()
 from matplotlib.transforms import Bbox
 xx,yy,zz=proj3d.proj_transform(pts[:,0],pts[:,1],pts[:,2],ax.get_proj())
 screen=ax.transData.transform(np.column_stack([xx,yy]))
 bounds=[Bbox.from_extents(*screen.min(0),*screen.max(0))]+[a.get_window_extent(fig.canvas.get_renderer()) for a in labels]
 b=Bbox.union(bounds).expanded(1.08,1.10).transformed(fig.dpi_scale_trans.inverted())
 fig.savefig(D/f'bank-{name}-annotated.png',dpi=200,bbox_inches=b,facecolor=fig.get_facecolor());plt.close(fig)
