from pathlib import Path
p=Path('src/backends/physical.js');s=p.read_text()
pairs=[
('  const mechanisms=new Map();','  const mechanisms=new Map();\n  const bodyById=new Map();'),
('      if(body.drive) driven.push({rigid,drive:body.drive});','      bodyById.set(body.id,rigid);\n      if(body.drive) driven.push({rigid,drive:body.drive});'),
('    return {\n      mechanismSnapshot()','''    return {
      allContacts(id) {
        const a=marbles.get(id), out={};
        if(!a)throw Error('Unknown marble');
        for(const [name,b] of bodyById){
          let solver=0,impulse=0;
          for(let i=0;i<a.numColliders();i++)for(let j=0;j<b.numColliders();j++)
            world.contactPair(a.collider(i),b.collider(j),m=>{
              solver+=m.numSolverContacts();
              for(let k=0;k<m.numContacts();k++)impulse+=Math.abs(m.contactImpulse(k));
            });
          if(solver>0||impulse>0)out[name]={solver,impulse};
        }
        return out;
      },
      mechanismSnapshot()''')]
for a,b in pairs:
 assert s.count(a)==1
 s=s.replace(a,b)
p.write_text(s)
