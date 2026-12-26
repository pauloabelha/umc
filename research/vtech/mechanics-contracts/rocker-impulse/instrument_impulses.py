from pathlib import Path
p=Path('src/backends/physical.js');s=p.read_text()
pairs=[
('  const bodyById=new Map();','  const bodyById=new Map();\n  const pieceByHandle=new Map();'),
('      for(const piece of pieces) {','      for(const [pieceIndex,piece] of pieces.entries()) {'),
('        world.createCollider(collider\n          .setTranslation(...piece.position).setRotation({x,y,z,w}).setFriction(body.friction).setRestitution(body.restitution),rigid);',
 '        const created=world.createCollider(collider\n          .setTranslation(...piece.position).setRotation({x,y,z,w}).setFriction(body.friction).setRestitution(body.restitution),rigid);\n        pieceByHandle.set(created.handle,{body:body.id,pieceIndex,offset:piece.position});'),
('      allContacts(id) {', '''      rockerManifolds(id) {
        const a=marbles.get(id), out=[];
        if(!a)throw Error('Unknown marble');
        const vec=v=>v?[v.x,v.y,v.z]:null;
        for(const [name,b] of bodyById){
          if(!name.endsWith('/rocker'))continue;
          for(let i=0;i<a.numColliders();i++)for(let j=0;j<b.numColliders();j++){
            const c=b.collider(j),piece=pieceByHandle.get(c.handle);
            world.contactPair(a.collider(i),c,(m,flipped)=>{
              const n=vec(flipped?m.localNormal1():m.localNormal2());
              const contacts=[];
              for(let k=0;k<m.numContacts();k++){
                const q=vec(flipped?m.localContactPoint1(k):m.localContactPoint2(k));
                contacts.push({q,marbleQ:vec(flipped?m.localContactPoint2(k):m.localContactPoint1(k)),normalImpulse:m.contactImpulse(k),tangentImpulse:[m.contactTangentImpulseX(k),m.contactTangentImpulseY(k)],distance:m.contactDist(k)});
              }
              const solver=[];
              for(let k=0;k<m.numSolverContacts();k++)solver.push({point:vec(m.solverContactPoint(k)),distance:m.solverContactDist(k)});
              out.push({piece,flipped,localNormal:n,worldNormal:vec(m.normal()),friction:m.friction(),restitution:m.restitution(),contacts,solver});
            });
          }
        }
        return out;
      },
      allContacts(id) {''')]
for a,b in pairs:
    assert s.count(a)==1,a
    s=s.replace(a,b)
p.write_text(s)
