"""Create isolated copy from verified source bytes; modify observation only."""
import json,hashlib,sys,pathlib,shutil
P=pathlib.Path(__file__).resolve().parent
repo=pathlib.Path(sys.argv[1]).resolve();dst=pathlib.Path(sys.argv[2]).resolve()
assert dst.is_dir() and not list(dst.iterdir()), 'Empty isolated directory required'
pin=json.loads((P/'source-pin.json').read_text())
for rel,h in pin['files'].items():
    b=(repo/rel).read_bytes();assert hashlib.sha256(b).hexdigest()==h,rel
    f=dst/rel;f.parent.mkdir(parents=True,exist_ok=True);f.write_bytes(b)
(dst/'node_modules').symlink_to((repo/'node_modules').resolve(),target_is_directory=True)
(dst/'package.json').write_text('{"type":"module"}\n')
p=dst/'src/backends/physical.js';s=p.read_text()
pairs=[
('  const mechanisms=new Map();','  const mechanisms=new Map();\n  const pieceByHandle=new Map(), bodyById=new Map();'),
('      for(const piece of pieces) {','      bodyById.set(body.id,rigid);\n      for(const [pieceIndex,piece] of pieces.entries()) {'),
('        world.createCollider(collider\n          .setTranslation(...piece.position).setRotation({x,y,z,w}).setFriction(body.friction).setRestitution(body.restitution),rigid);',
 '        const created=world.createCollider(collider\n          .setTranslation(...piece.position).setRotation({x,y,z,w}).setFriction(body.friction).setRestitution(body.restitution),rigid);\n        pieceByHandle.set(created.handle,{body:body.id,pieceIndex});'),
('      dispose() { world.free(); },', '''      diagnostics(id) {
        const body=marbles.get(id), ball=body.collider(0), pairs=[], contacts=[];
        const vec=v=>[v.x,v.y,v.z];
        world.contactPairsWith(ball,c=>pairs.push(c));
        for(const c of pairs){
          const piece=pieceByHandle.get(c.handle);if(!piece)throw Error('Unknown contact collider');
          let solver=0,positive=0,impulse=0;
          world.contactPair(ball,c,(m)=>{
            solver+=m.numSolverContacts();
            for(let k=0;k<m.numContacts();k++){
              const n=m.contactImpulse(k);
              if(n>0){positive++;impulse+=n;}
            }
          });
          if(solver||positive)contacts.push({...piece,solver,positive,impulse});
        }
        contacts.sort((a,b)=>a.body.localeCompare(b.body)||a.pieceIndex-b.pieceIndex);
        const rotor=[...bodyById].find(([id])=>id.endsWith('/rotor'))[1],q=rotor.rotation();
        return {spin:vec(body.angvel()),rotorPosition:vec(rotor.translation()),rotorRotation:[q.x,q.y,q.z,q.w],contacts};
      },
      dispose() { world.free(); },''')]
for a,b in pairs:
    assert s.count(a)==1,a
    s=s.replace(a,b)
p.write_text(s)
print(hashlib.sha256(p.read_bytes()).hexdigest())
