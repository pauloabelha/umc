"""Conservative screen of the return segment envelopes, with explicit seam exceptions."""
import itertools, json, math, sys
row=json.load(sys.stdin)[0]
def add(a,b):return [x+y for x,y in zip(a,b)]
def transform(x,q):
 u=q[:3]; z=q[3]
 dot=sum(i*j for i,j in zip(u,x)); k=sum(i*i for i in u)
 cross=[u[1]*x[2]-u[2]*x[1],u[2]*x[0]-u[0]*x[2],u[0]*x[1]-u[1]*x[0]]
 return [2*dot*a+(z*z-k)*b+2*z*c for a,b,c in zip(u,x,cross)]
def bounds(v):return list(zip(map(min,zip(*v)),map(max,zip(*v))))
def vertices(shape):
 if shape['kind']=='box':
  return list(itertools.product(*[[-size/2,size/2] for size in shape['size']]))
 if shape['kind']=='trimesh':
  i=iter(shape['vertices']);return list(zip(i,i,i))
 if shape['kind']=='compound':return [p for child in shape['children'] for p in world(child)]
 raise AssertionError(shape['kind'])
def world(body):return [add(body['position'],transform(p,body['rotation'])) for p in vertices(body.get('collisionShape',body['shape']))]
def driven(body):
 shape=body.get('collisionShape',body['shape'])
 points=vertices(shape); center=body['position']
 if 'drive' in body and body['drive']['kind']=='rotation':
  axes=[transform(v,body['rotation']) for v in [(1,0,0),(0,1,0),(0,0,1)]]
  # Full turns of each corner around the local Z drive axis.
  return [(min(center[i]+axes[2][i]*z-math.hypot(x,y)*math.hypot(axes[0][i],axes[1][i]) for x,y,z in points),
           max(center[i]+axes[2][i]*z+math.hypot(x,y)*math.hypot(axes[0][i],axes[1][i]) for x,y,z in points)) for i in range(3)]
 if body['motion']!='fixed':
  rad=max(math.hypot(*p) for p in points)
  return [(x-rad,x+rad) for x in center]
 return bounds(world(body))
mesh=world(row['return'])
against={b['id']:driven(b) for b in row['prior']}
def mul(a,k):return [k*x for x in a]
def sub(a,b):return add(a,mul(b,-1))
def cross(a,b):return [a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]]
def dot(a,b):return sum(x*y for x,y in zip(a,b))
def triangle_box_gap(t,b):
 q=b['rotation']; iq=[-q[0],-q[1],-q[2],q[3]]
 t=[transform(sub(p,b['position']),iq) for p in t]
 basis=[[1,0,0],[0,1,0],[0,0,1]]
 edges=[sub(t[(j+1)%3],t[j]) for j in range(3)]
 axes=basis+[cross(edges[0],edges[1])]+[cross(e,a) for e in edges for a in basis]
 def test(a):
  v=[dot(x,a) for x in t]; r=sum(abs(x)*w/2 for x,w in zip(a,b['shape']['size']))
  return max(min(v)-r,-r-max(v))
 return max(test(mul(a,1/math.hypot(*a))) for a in axes if math.hypot(*a)>1e-12)
original={b['id']:b for b in row['prior']}
indices=row['return']['shape']['indices']
overlaps=[]
for j in range(len(row['points'])-1):
 a=bounds(mesh[j*8:j*8+16])
 for ident,b in against.items():
  gap=max(max(y-u,x-v) for (x,u),(y,v) in zip(a,b))
  if gap>-.00002:continue
  # Approved only at the two named boundaries; no other overlap is waived.
  seam=(j==0 and ident.startswith('lift4/out-')) or (j==len(row['points'])-2 and ident.startswith('bit-0/in-'))
  report=dict(segment=j,id=ident,aabb_gap_m=gap,named_seam=seam)
  if seam:
   facets=indices[j*48:j*48+48]
   gaps=[triangle_box_gap([mesh[idx] for idx in facets[i:i+3]],original[ident]) for i in range(0,48,3)]
   report['min_triangle_box_gap_m']=min(gaps)
   report['touching_or_penetrating_facets']=[i//2 for i,g in enumerate(gaps) if g<=0]
  overlaps.append(report)
print(json.dumps(dict(pass_bulk=all(x['named_seam'] for x in overlaps),overlaps=overlaps),indent=2))
