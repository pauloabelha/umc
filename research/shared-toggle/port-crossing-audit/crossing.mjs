// Observer only. Metres and seconds. "inside" describes the sample chord,
// not continuous ball motion or a successful downstream state change.
const dot = (a,b) => a.reduce((s,v,i)=>s+v*b[i],0);
const relative = (a,b) => a.map((v,i)=>v-b[i]);

export function inwardCrossing(before,after,port,{side,up,edgeBand,contactAmbiguous=false}) {
  if (before.id == null || before.id !== after.id) return {kind:'different-body'};
  if (!(after.time>before.time)) throw new Error('Samples must be ordered');
  // The circuit supplies unit, orthogonal port vectors.
  const d0=dot(relative(before.position,port.position),port.normal);
  const d1=dot(relative(after.position,port.position),port.normal);
  if (!(d0>0 && d1<=0)) return {kind:'no-inward-crossing'};
  const fraction=d0/(d0-d1);
  const point=before.position.map((v,i)=>v+fraction*(after.position[i]-v));
  const local=relative(point,port.position), n=port.normal, u=port.up;
  const s=[n[1]*u[2]-n[2]*u[1],n[2]*u[0]-n[0]*u[2],n[0]*u[1]-n[1]*u[0]];
  const across=dot(local,s), height=dot(local,u);
  const clearance=Math.min(across-side[0],side[1]-across,height-up[0],up[1]-height);
  const verdict=contactAmbiguous||Math.abs(clearance)<=edgeBand?'uncertain':
    clearance>0?'inside':'outside';
  return {kind:'chord-crossing',id:before.id,bracket:[before.time,after.time],point,
    across,height,clearance,verdict};
}
