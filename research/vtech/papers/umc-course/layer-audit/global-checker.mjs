// Independent validation of the candidate's global transport graph.
// No call to global.chain() is used to derive the expected path.
import assert from 'node:assert/strict';
export function checkGlobal(native,layout){
 const g=layout.global,n=native.initial.length,term=[...new Set(native.wire.filter(x=>x<0))];
 assert.equal(layout.roomCount,n);assert.equal(g.n,n);
 assert.ok(Number.isInteger(g.mergerCount)&&g.mergerCount>=0);
 const sourceN=3*n+1,routeN=sourceN+g.mergerCount;
 assert.equal(g.routeN,routeN);
 for(const a of [g.srcX,g.dstX,g.continuation,g.routeForSource])assert.equal(a.length,routeN);
 const base=n*layout.stride+8,launch=base+8*term.length,mergeBase=launch+8;
 const sourceX=s=>s<3*n?layout.roomSocket(Math.floor(s/3),2+s%3)[0]:
  s===3*n?launch:mergeBase+16*(s-sourceN)+8;
 const targetX=t=>t>=0?layout.roomSocket(t>>1,t&1)[0]:base+8*term.indexOf(t);
 const allowedTargets=new Set([...native.wire,native.entry].map(targetX));
 const inletUse=new Set(),finalUse=new Set(),used=new Set();
 const helpers=new Map();
 for(let s=0;s<routeN;s++){
  const r=g.routeForSource[s];
  assert.ok(Number.isInteger(r)&&r>=0&&r<routeN,'invalid source route');
  assert.ok(!used.has(r),'duplicate route assignment');used.add(r);
  assert.equal(g.srcX[r],sourceX(s),'incorrect route source coordinate');
  const d=g.dstX[r],c=g.continuation[r];
  if(c===-1){
   assert.ok(allowedTargets.has(d),'unknown final socket');
   assert.ok(!finalUse.has(d),'multiple routes terminate directly at one socket');
   finalUse.add(d);
  }else{
   assert.ok(Number.isInteger(c)&&c>=sourceN&&c<routeN,'invalid merge continuation');
   const b=mergeBase+16*(c-sourceN),k=d===b?0:d===b+4?1:-1;
   assert.ok(k>=0,'route does not enter selected merge inlet');
   const addr=2*(c-sourceN)+k;
   assert.ok(!inletUse.has(addr),'two routes enter same merge inlet');inletUse.add(addr);
   helpers.set(c,(helpers.get(c)??0)+1);
  }
 }
 assert.equal(used.size,routeN);assert.equal(inletUse.size,2*g.mergerCount);
 assert.equal(finalUse.size,allowedTargets.size);
 assert.equal(helpers.size,g.mergerCount);
 assert.ok([...helpers.values()].every(n=>n===2));
 // Resolve each original source and the launcher, detecting cycles without
 // assuming index ordering. Every continuation must follow a declared,
 // already validated merge output. Check final endpoint independently.
 const chains=[],reached=new Set();
 for(let s=0;s<sourceN;s++){
  let current=s,path=[],seen=new Set();
  for(;;){
   assert.ok(!seen.has(current),'merge cycle');seen.add(current);
   const r=g.routeForSource[current];path.push(r);reached.add(r);
   const c=g.continuation[r];
   if(c===-1){
    const expected=s===3*n?native.entry:native.wire[s];
    assert.equal(g.dstX[r],targetX(expected),'wrong completed global destination');
    break;
   }
   current=c;
  }
  chains.push(path);
 }
 assert.equal(reached.size,routeN,'unreachable transport route');
 const chain=(site,out)=>{assert.ok(Number.isInteger(site)&&site>=0&&site<n&&Number.isInteger(out)&&out>=0&&out<3);return chains[site*3+out];};
 return {routeN,merges:g.mergerCount,launcher:chains[3*n],chain,checkReported(site,out,route){assert.deepEqual(route,chain(site,out),'reported global chain differs');return route.length;}};
}
