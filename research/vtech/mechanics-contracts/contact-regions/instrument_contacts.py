from pathlib import Path
p=Path('src/backends/physical.js')
s=p.read_text()
needle='    return {\n      mechanismSnapshot()'
replacement='''    return {
      contactSnapshot(idA, idB, mechanismId) {
        const a=marbles.get(idA), b=marbles.get(idB), rocker=mechanisms.get(mechanismId);
        function contact(one, two) {
          let solverContacts=0, normalImpulse=0, manifolds=0;
          if(!one||!two)return {solverContacts,normalImpulse,manifolds};
          for(let i=0;i<one.numColliders();i++)for(let j=0;j<two.numColliders();j++)
            world.contactPair(one.collider(i),two.collider(j),(m)=>{
              manifolds++;
              solverContacts+=m.numSolverContacts();
              for(let k=0;k<m.numContacts();k++)normalImpulse+=Math.abs(m.contactImpulse(k));
            });
          return {solverContacts,normalImpulse,manifolds};
        }
        return {aR:contact(a,rocker),bR:contact(b,rocker),ab:contact(a,b)};
      },
      mechanismSnapshot()'''
assert s.count(needle)==1
p.write_text(s.replace(needle,replacement))
