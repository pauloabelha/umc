"""Fixed OBB separation, ribbon triangles vs OBB, and full rotor-sweep AABBs."""
import itertools,json,math,sys
row=json.load(sys.stdin)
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

def boxes_gap(a,b):
    ux=[transform(v,a['rotation']) for v in [(1,0,0),(0,1,0),(0,0,1)]]
    vx=[transform(v,b['rotation']) for v in [(1,0,0),(0,1,0),(0,0,1)]]
    axes=ux+vx+[cross(u,v) for u in ux for v in vx]
    center=sub(a['position'],b['position'])
    def rad(n,body,frame):return sum(abs(dot(n,x))*t/2 for x,t in zip(frame,body['shape']['size']))
    return max(abs(dot(center,n))-rad(n,a,ux)-rad(n,b,vx)
        for raw in axes if (d:=math.hypot(*raw))>1e-10 for n in [mul(raw,1/d)])

def bounds_gap(a,b):
    return max(max(x-v,y-u) for (x,u),(y,v) in zip(a,b))

def swept(body):
    u,v,w=[transform(axis,body['rotation']) for axis in [(1,0,0),(0,1,0),(0,0,1)]]
    center=body['position']
    # Sufficient full-turn envelope per child, not one bounding box for
    # all children (the shared shaft in particular does not occupy the
    # angular radius of the read and blind rollers).
    return [[(min(center[i]+w[i]*z-math.hypot(x,y)*math.hypot(u[i],v[i]) for x,y,z in world(child)),
              max(center[i]+w[i]*z+math.hypot(x,y)*math.hypot(u[i],v[i]) for x,y,z in world(child)))
             for i in range(3)] for child in body['shape']['children']]

pairs=[]
def pair(a,b,m,g):
    if g<=.000020:pairs.append(dict(first=a,second=b,method=m,separatingGapM=g))
for f in row['mounted']:
 for old in row['source']:
    a,b=f['id'],old['id']
    if f['motion']==old['motion']=='fixed':
        pair(a,b,'exact OBB',boxes_gap(f,old))
    elif f['motion']!='fixed' and old['motion']!='fixed':
        pair(a,b,'per-child full sweeps',min(bounds_gap(x,y) for x in swept(f) for y in swept(old)))
    else:
        m,p=(f,old) if f['motion']!='fixed' else (old,f)
        pair(a,b,'per-child full sweep / fixed AABB',min(bounds_gap(x,bounds(world(p))) for x in swept(m)))

body=row['route']['body']
points=world(body)
indices=body['shape']['indices']
for j in range(len(row['route']['points'])-1):
    section=bounds(points[j*8:j*8+16])
    if row['route'].get('relieved'):
        starts=0 if j==0 else 12+(j-1)*48
        facets=indices[starts:starts+(12 if j==0 else 48)]
    else:
        starts=j*48; facets=indices[starts:starts+48]
    for old in row['source']+row['mounted']:
        fixed=old['motion']=='fixed'
        broad=bounds_gap(section,bounds(world(old))) if fixed else min(bounds_gap(section,x) for x in swept(old))
        if broad>.000020:continue
        gap=(min(triangle_box_gap([points[i] for i in facets[k:k+3]],old) for k in range(0,len(facets),3))
             if fixed else broad)
        pair('return segment '+str(j),old['id'],'exact triangle / OBB' if fixed else 'per-child full sweep / triangle-section AABB',gap)
# Floor mates geometrically touch at the first plane but cannot penetrate;
# require floating-point zero, not an if-on-direction exception.
touch=lambda p:p['first']=='return segment 0' and p['second']=='read-lift/out-floor' and p['separatingGapM']>=-1e-12
print(json.dumps(dict(passStrict=all(map(touch,pairs)),nearOrOverlapping=pairs),indent=2))
