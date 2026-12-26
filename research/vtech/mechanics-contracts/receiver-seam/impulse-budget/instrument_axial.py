"""Only additional read-only contact observations."""
from pathlib import Path
p=Path('src/backends/physical.js');s=p.read_text()
needle='      mechanismSnapshot() {'
assert s.count(needle)==1
new='''      axialContacts(id) {
        const a=marbles.get(id), out=[];
        if(!a)throw Error('Unknown marble');
        for(const [name,b] of bodyById) {
          for(let i=0;i<a.numColliders();i++)for(let j=0;j<b.numColliders();j++)
            world.contactPair(a.collider(i),b.collider(j),m=>{
              const nx=m.normal().x;
              for(let k=0;k<m.numContacts();k++){
                const jn=m.contactImpulse(k),jt1=m.contactTangentImpulseX(k),jt2=m.contactTangentImpulseY(k);
                if(jn!==0 || jt1!==0 || jt2!==0) out.push({name,nx,jn,jt1,jt2});
              }
            });
        }
        return out;
      },
'''
s=s.replace(needle,new+needle);p.write_text(s)
