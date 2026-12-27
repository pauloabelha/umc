/** Alternative *unmeasured* magnet law. Coordinates in cells, normalized to the
 * original Gaussian force at mid-strip tangent; no success-driven calibration.
 * 24 normal-oriented point dipoles at the original field sampling positions.
 * For a linear induced magnetic dipole the force is proportional to ∇|B|².
 */
export function gradFieldSquared(p,spots,m) {
 const b=[0,0,0],J=Array.from({length:3},()=>[0,0,0]);
 for(const q of spots) {
  const r=p.map((v,i)=>v-q[i]),r2=r.reduce((s,v)=>s+v*v,0);
  const l=Math.sqrt(r2),r3=r2*l,r5=r3*r2,r7=r5*r2;
  if(l<.1) throw new Error("Dipole approximation outside its domain");
  const mr=r.reduce((s,v,i)=>s+v*m[i],0);
  for(let i=0;i<3;i++){
   b[i]+=3*r[i]*mr/r5-m[i]/r3;
   for(let j=0;j<3;j++)J[i][j]+=3*(i===j?1:0)*mr/r5+3*r[i]*m[j]/r5-15*r[i]*mr*r[j]/r7+3*m[i]*r[j]/r5;
  }
 }
 return b.map((_,j)=>2*b.reduce((sum,v,i)=>sum+v*J[i][j],0));
}
export function dipoleForce(p,strip,PITCH,sigma,field,mass,gravity) {
 const normal=[...strip.up,0],mid=strip.p(strip.span/2,-strip.radius),spots=strip.spots;
 const g0=gradFieldSquared(mid,spots,normal),g=gradFieldSquared(p,spots,normal);
 const gaussian=spots.reduce((sum,q)=>{const d=q.map((v,i)=>v-mid[i]);return sum+Math.exp(-d.reduce((s,v)=>s+v*v,0)/(2*sigma*sigma))*d.reduce((s,v,i)=>s+v*normal[i],0);},0)*field*mass*gravity/(sigma*spots.length);
 const denom=g0.reduce((s,v,i)=>s+v*normal[i],0);
 if(!Number.isFinite(denom)||denom<=0)throw new Error("non-attractive reference");
 return g.map(v=>v*gaussian/denom);
}
