/**
 * Cheap height-only relaxation over the existing component graph.
 * Component translations are vertex potentials; local port offsets are
 * invariant. This is a necessary geometric bound, not a kinetic proof.
 */
const nonnegative=x=>Number.isFinite(x)&&x>=0;
const delta=e=>{
 if(!Number.isFinite(e.from.height)||!Number.isFinite(e.to.height))
  throw Error('Unmeasured port height: '+e.id);
 return e.to.height-e.from.height;
};
function elevation(z,id){
 if(!Object.hasOwn(z,id)||!Number.isFinite(z[id]))throw Error('Unknown elevation '+id);
 return z[id];
}
export function liftPlan(edges,z,{liftHeight,minDrop=0,reserve=0}={}){
 if(!Number.isFinite(liftHeight)||liftHeight<=0||!nonnegative(minDrop)||!nonnegative(reserve))throw Error('Invalid lift dimensions');
 const rows=edges.map(e=>{
  const rise=delta(e)+elevation(z,e.to.component)-elevation(z,e.from.component);
  const drop=e.minDrop??minDrop,margin=e.reserve??reserve;
  if(!nonnegative(drop)||!nonnegative(margin))throw Error('Invalid route drop or reserve');
  const lifts=Math.max(0,Math.ceil((rise+drop+margin)/liftHeight));
  return {id:e.id,rise,lifts,slack:lifts*liftHeight-rise-drop,reserve:margin,allowed:e.powered!==false||lifts===0};
 });
 return {rows,total:rows.reduce((n,r)=>n+r.lifts,0),minSlack:rows.length?Math.min(...rows.map(r=>r.slack)):Infinity,feasible:rows.every(r=>r.allowed)};
}
export function cycleLiftBound(cycle,{liftHeight,minDrop=0,reserve=0}={}){
 if(!cycle.length||!Number.isFinite(liftHeight)||liftHeight<=0||!nonnegative(minDrop)||!nonnegative(reserve))throw Error('Invalid cycle');
 let rise=0;
 for(let i=0;i<cycle.length;i++){
  const e=cycle[i],next=cycle[(i+1)%cycle.length];
  if(e.to.component!==next.from.component)throw Error('Not a closed component walk');
  const drop=e.minDrop??minDrop,margin=e.reserve??reserve;
  if(!nonnegative(drop)||!nonnegative(margin))throw Error('Invalid route drop or reserve');
  rise+=delta(e)+drop+margin;
 }
 return {rise,lifts:Math.max(0,Math.ceil(rise/liftHeight))};
}
