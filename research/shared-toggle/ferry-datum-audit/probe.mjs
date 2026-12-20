import {ferry} from './src/components/ferry.js';
import {multiply} from './src/geometry/transforms.js';
const m=ferry().physical('datum');
const rotor=m.bodies.find(x=>x.drive?.kind==='rotation');
const fixed=m.bodies.filter(x=>x.motion==='fixed');
const conj=q=>q.map((x,i)=>i===3?x:-x);
const rot=(q,p)=>multiply(multiply(q,[...p,0]),conj(q)).slice(0,3);
const tol=.0005;
function witness(p,b) {
 if(b.shape.kind!=='box')throw Error('unsupported collider');
 const wp=rot(rotor.rotation,p).map((x,i)=>x+rotor.position[i]);
 const bp=rot(conj(b.rotation),wp.map((x,i)=>x-b.position[i]));
 const qb=multiply(conj(b.rotation),rotor.rotation);
 const columns=[0,1,2].map(i=>rot(qb,[0,1,2].map(j=>+(i===j))));
 return 1000*Math.min(...bp.map((x,i)=>b.shape.size[i]/2-Math.abs(x)-tol*columns.reduce((s,c)=>s+Math.abs(c[i]),0)));
}
const check=(ps,bs)=>Object.fromEntries(ps.map(([name,p])=>[name,bs.map(b=>[b.id,witness(p,b)]).filter(([,v])=>v>0)]));
const rear=[['shaft',[0,0,-.024]],['bearing',[.005,0,-.024]]],front=rear.map(([n,[x,y,z]])=>[n,[x,y,-z]]);
const intact=check(rear,fixed),cut=check(rear,fixed.filter(b=>b.id!=='datum/retainer')),mirror=check(front,fixed);
if(!['shaft','bearing'].every(n=>intact[n].some(([k])=>k==='datum/retainer')&&!cut[n].length&&!mirror[n].length))throw Error('witness hypothesis rejected');
console.log(JSON.stringify({fixedCount:fixed.length,robustInteriorMM:{intact,cut,mirror},conditionalCarriedRadialGapMM:39-11-8-.5*Math.SQRT2,scope:'AABB interior point only; empty controls do not prove clearance. Conditional radial gap excludes transition arcs.',loadedTrial:false},null,2));
