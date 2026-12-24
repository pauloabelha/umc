// Compressed integer-cell paths. Never build a dense 3D array.
// Every lookup is limited to unique endpoint columns / unique depth lanes.
function pointAt(s,k){if(!Number.isSafeInteger(k)||k<0||k>s.steps)throw Error('Invalid cell index');if(!s.steps)return [...s.from];return s.from.map((v,i)=>v+(s.to[i]-v)*k/s.steps);}
function contains(s,p){if(!s.steps)return s.from.every((v,i)=>v===p[i]);const a=s.to.findIndex((v,i)=>v!==s.from[i]);const k=(p[a]-s.from[a])*s.steps/(s.to[a]-s.from[a]);return Number.isInteger(k)&&k>=0&&k<=s.steps&&pointAt(s,k).every((v,i)=>v===p[i]);}
export class LatticeIndex {
 constructor(plan){
  if(plan.strategy!=='depth-lanes')throw Error('Top view requires separated depth lanes');
  this.plan=plan;this.columns=new Map();this.lanes=new Map();this.ports=new Map();this.modules=new Map(plan.modules.map(m=>[m.id,m]));this.out=new Map();
  for(const p of Object.values(plan.ports))this.ports.set(p.cell[0],p);
  for(const r of plan.routes){this.columns.set(plan.ports[r.from].cell[0],r);this.columns.set(plan.ports[r.to].cell[0],r);this.lanes.set(r.lane,r);this.out.set(r.from,r);}
 }
 lookup(cell){
  const [x,y,z]=cell,p=this.ports.get(x);
  if(y===0&&z===0&&p)return {kind:this.modules.get(p.module).kind,owner:p.module,port:p.id,cell};
  const routes=new Set([this.columns.get(x),this.lanes.get(z)]);
  for(const r of routes){if(!r)continue;for(let i=r.segments.length-1;i>=0;i--){const s=r.segments[i];if(contains(s,cell))return {kind:s.kind,owner:'wire '+r.id+' / segment '+i,route:r.id,segment:i,cell};}}
  return null;
 }
 // Reconstruct the literal lowered route from the observed S/L outlet. All
 // fan-ins are passive merges; no alternative branch chosen at runtime.
 transfer(site,out,dst){
  let r=this.out.get('s'+site+'/o'+out),seen=new Set();const routes=[];
  while(r){if(seen.has(r.id))throw Error('Merge cycle');seen.add(r.id);routes.push(r);const p=this.plan.ports[r.to],m=this.modules.get(p.module);if(m.kind!=='merge')break;r=this.out.get(m.outputs[0]);}
  const expected=dst>=0?'s'+(dst>>1)+'/i'+(dst&1):'exit'+(-dst)+'/i0';
  if(routes.at(-1)?.to!==expected)throw Error('Transport disagrees with actual S/L exit');
  return new TransferCursor(this,routes);
 }
}
export class TransferCursor {
 constructor(index,routes){this.index=index;this.routes=routes;this.parts=[];let n=0;
  for(const r of routes){for(const [i,s] of r.segments.entries()){if(!s.steps)continue;this.parts.push({r,i,s,start:n,end:n+s.steps});n+=s.steps;}}
  this.total=n;this.offset=0;
 }
 seek(k){if(!Number.isSafeInteger(k)||k<0||k>this.total)throw Error('Cell cursor out of range');this.offset=k;return this.locate();}
 advance(n=1){return this.seek(Math.min(this.total,this.offset+n));}
 get done(){return this.offset===this.total;}
 locate(){let a=0,b=this.parts.length-1;while(a<b){const m=(a+b)>>1;if(this.offset>=this.parts[m].end)a=m+1;else b=m;}
  const x=this.parts[a],k=this.offset-x.start,cell=pointAt(x.s,k),owner=this.index.lookup(cell);
  return {cell,owner,route:x.r.id,segment:x.i,local:k,offset:this.offset,total:this.total,atModulePort:k===0&&x.i===0};
 }
}
export function drawTop(canvas,index,cursor,{radius=8}={}){
 const ctx=canvas.getContext('2d'),w=canvas.width,h=canvas.height,n=2*radius+1,scale=Math.min(w,h)/n,[cx,y,cz]=cursor.cell;
 ctx.clearRect(0,0,w,h);ctx.fillStyle='#f4f3e9';ctx.fillRect(0,0,w,h);
 const palette={'shared-switch':'#559461','merge':'#df9d43','terminal':'#e6bf40','input-station':'#d48135','powered-up':'#277cba','descending-ramp':'#939b9b','gravity-down':'#417cbb'};
 for(let i=0;i<n;i++)for(let j=0;j<n;j++){
  const cell=[cx+i-radius,y,cz+j-radius],owner=index.lookup(cell),px=i*scale,py=j*scale;
  ctx.fillStyle=owner?palette[owner.kind]??'#9ca9a0':'#f8f7ef';ctx.fillRect(px+.5,py+.5,scale-1,scale-1);ctx.strokeStyle='#d8ddd4';ctx.strokeRect(px+.5,py+.5,scale-1,scale-1);
 }
 const center=(radius+.5)*scale;ctx.strokeStyle='#d27b20';ctx.lineWidth=3;ctx.strokeRect(radius*scale+1,radius*scale+1,scale-2,scale-2);ctx.fillStyle='#fff';ctx.beginPath();ctx.arc(center,center,scale*.27,0,2*Math.PI);ctx.fill();ctx.strokeStyle='#aa541e';ctx.stroke();
 return cursor;
}
