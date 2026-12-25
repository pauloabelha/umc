import json,numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from mpl_toolkits.mplot3d.art3d import Poly3DCollection
rows=json.load(open('bank-projections.json'))
for label,rs in [('dec',rows[:3]),('inc',rows[3:])]:
 fig=plt.figure(figsize=(8,2.9),facecolor='#F4F3EF')
 ax=fig.add_subplot(111,projection='3d');allp=[]
 for r in rs:
  faces=[np.array([[v['x'],v['z'],v['y']] for v in f['v']]) for f in r['faces']]
  allp.extend(faces);ax.add_collection3d(Poly3DCollection(faces,facecolors=[f['color'] for f in r['faces']],edgecolors='none'))
  pts=np.vstack(faces)
 allp=np.vstack(allp);mid=(allp.min(0)+allp.max(0))/2;d=np.ptp(allp,axis=0);ext=max(d)*.59
 ax.set_xlim(mid[0]-ext,mid[0]+ext);ax.set_ylim(mid[1]-ext,mid[1]+ext);ax.set_zlim(mid[2]-ext,mid[2]+ext)
 ax.set_box_aspect((1,1,1));ax.set_proj_type('ortho');ax.view_init(34,-66 if label=='inc' else 114);ax.set_axis_off();ax.set_facecolor('#F4F3EF')
 fig.subplots_adjust(left=0,right=1,top=1,bottom=0)
 fig.savefig('bank-'+label+'.png',dpi=170,bbox_inches='tight',pad_inches=.04,facecolor=fig.get_facecolor());plt.close(fig)
