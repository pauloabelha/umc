// Conditional physical backend. Generates a finite, collision-free *centreline*
// embedding on a cubic lattice, with explicit unresolved mechanical contracts.
// It does not pretend that a stock VTech S/L room or lifting handoff is qualified.
const KEY=(site,side,index)=>site+'/'+side+index;
export function lowerToLattice(cpu,{strategy='depth-lanes'}={}){
 const modules=[],links=[],incoming=new Map(),ports=new Map();
 const add=(id,kind,ins,outs,contract)=>{const mod={id,kind,inputs:Array.from({length:ins},(_,i)=>KEY(id,'i',i)),outputs:Array.from({length:outs},(_,i)=>KEY(id,'o',i)),contract};modules.push(mod);return mod;};
 const merge=(from,to)=>links.push({from,to});
 const target=dst=>dst>=0?KEY('s'+(dst>>1),'i',dst&1):KEY('exit'+(-dst),'i',0);
 const queue=(from,to)=>{if(!incoming.has(to))incoming.set(to,[]);incoming.get(to).push(from);};
 for(let i=0;i<cpu.initial.length;i++)add('s'+i,'shared-switch',2,3,'S/L local old-state branch and toggle; repeated asynchronous reuse; physical stock not qualified');
 const terminalIds=[...new Set(cpu.wire.filter(v=>v<0))];for(const n of terminalIds)add('exit'+(-n),'terminal',1,0,'stable catch; terminal identity observed');
 const launcher=add('launch','input-station',0,1,'same control marble held until external release');queue(launcher.outputs[0],target(cpu.entries[0]));
 for(let i=0;i<cpu.initial.length;i++)for(let j=0;j<3;j++)queue(KEY('s'+i,'o',j),target(cpu.wire[i*3+j]));
 let m=0;
 for(const [to,list] of incoming){
  // A binary passive collector for every extra incoming wire. No state,
  // duplication, or branch decisions are added by this lowering.
  let q=list.slice();while(q.length>1){const level=[];for(let i=0;i<q.length;i+=2){if(i+1===q.length){level.push(q[i]);continue;}const x=add('merge'+m++,'merge',2,1,'two directed inlets, one outlet, singleton marble');merge(q[i],x.inputs[0]);merge(q[i+1],x.inputs[1]);level.push(x.outputs[0]);}q=level;}merge(q[0],to);
 }
 let x=0;for(const mod of modules){const start=x;for(const p of [...mod.inputs,...mod.outputs]){ports.set(p,{id:p,cell:[x,0,0],face:'+y',direction:p.includes('/i')?'input':'output',module:mod.id});x+=4;}mod.reservedInterface={xMin:start-1,xMax:x-3,yMax:0,zMax:0};x+=4;}
 // Each connection gets two unique vertical shafts on z=0 and its own
 // disjoint positive-z height band. Compact runs: do not enumerate cells.
 let nextBase=4,upTotal=0,downTotal=0,rampTotal=0,maxHeight=0;
 const bandRoutes=()=>links.map(({from,to},id)=>{
  const a=ports.get(from).cell[0],b=ports.get(to).cell[0],depth=4,dx=Math.abs(a-b),hops=2*depth+dx,base=nextBase,top=base+hops;
  nextBase=top+4;upTotal+=top;downTotal+=base;rampTotal+=hops;maxHeight=top;
  return {id,from,to,band:[base,top],segments:[
   {kind:'powered-up',from:[a,0,0],to:[a,top,0],steps:top},
   {kind:'descending-ramp',from:[a,top,0],to:[a,top-depth,depth],steps:depth},
   {kind:'descending-ramp',from:[a,top-depth,depth],to:[b,base+depth,depth],steps:dx},
   {kind:'descending-ramp',from:[b,base+depth,depth],to:[b,base,0],steps:depth},
   {kind:'gravity-down',from:[b,base,0],to:[b,0,0],steps:base}
  ]};
 });
 const depthRoutes=()=>{
  const maxDepth=4*links.length,maxSpan=links.reduce((m,{from,to})=>Math.max(m,Math.abs(ports.get(from).cell[0]-ports.get(to).cell[0])),0),H=2*maxDepth+maxSpan+8;
  maxHeight=H;
  return links.map(({from,to},id)=>{
   const a=ports.get(from).cell[0],b=ports.get(to).cell[0],z=4*(id+1),dx=Math.abs(a-b),high=H-z,mid=high-1,end=mid-dx,low=z+4;
   upTotal+=H;downTotal+=1+(end-low)+4;rampTotal+=2*z+dx;
   return {id,from,to,lane:z,segments:[
    {kind:'powered-up',from:[a,0,0],to:[a,H,0],steps:H},
    {kind:'descending-ramp',from:[a,H,0],to:[a,high,z],steps:z},
    {kind:'gravity-down',from:[a,high,z],to:[a,mid,z],steps:1},
    {kind:'descending-ramp',from:[a,mid,z],to:[b,end,z],steps:dx},
    {kind:'gravity-down',from:[b,end,z],to:[b,low,z],steps:end-low},
    {kind:'descending-ramp',from:[b,low,z],to:[b,4,0],steps:z},
    {kind:'gravity-down',from:[b,4,0],to:[b,0,0],steps:4}
   ]};
  });
 };
 if(!['depth-lanes','height-bands'].includes(strategy))throw Error('Unknown routing strategy');
 const routes=strategy==='depth-lanes'?depthRoutes():bandRoutes();
 const plan={strategy,format:'umc-conditional-lattice-plan-v1',units:'integer cells',modules,ports:Object.fromEntries(ports),routes,terminalIds,stats:{switchSites:cpu.initial.length,merges:m,routedConnections:routes.length,ports:ports.size,bounds:[x,maxHeight+1,strategy==='depth-lanes'?4*links.length+1:5],poweredAscentCellSteps:upTotal,descendingRampCellSteps:rampTotal,gravityDescentCellSteps:downTotal},physicalReady:false,unresolved:['Reusable stock S/L realization','Port adapters with five top-facing shafts','Actual lift/ramp/merge dimensions, clearance and stable handoffs','Input/reentry and terminal contract','Structural support and energy supply; model uses unbounded finite construction resources']};
 validateLatticePlan(plan,cpu);return plan;
}
const same=(a,b)=>a.every((v,i)=>v===b[i]);
export function validateLatticePlan(p,cpu){
 const used=new Set(),xs=new Set(),edgeFrom=new Map(),byId=new Map(p.modules.map(m=>[m.id,m]));
 for(const port of Object.values(p.ports)){const [x,y,z]=port.cell;if(!Number.isSafeInteger(x)||y!==0||z!==0||xs.has(x))throw Error('Port shaft overlap');xs.add(x);}
 let lastTop=-1;
 for(const r of p.routes){
  if(used.has(r.from)||used.has(r.to))throw Error('Wire cannot share a shaft');used.add(r.from);used.add(r.to);
  const f=p.ports[r.from],t=p.ports[r.to];if(f?.direction!=='output'||t?.direction!=='input')throw Error('Invalid port direction');
  const s=r.segments;if(!same(s[0].from,f.cell)||!same(s.at(-1).to,t.cell))throw Error('Endpoint mismatch');
  if(p.strategy==='height-bands'){const [low,high]=r.band;if(low<=lastTop+2||high<=low)throw Error('Bridge band overlap');lastTop=high;}
  else{
   const a=f.cell[0],b=t.cell[0],lane=r.lane,H=p.stats.bounds[1]-1,high=H-lane,low=4+lane;
   if(lane!==4*(r.id+1)||!same(s[0].to,[a,H,0])||!same(s[1].to,[a,high,lane])||!same(s[2].to,[a,high-1,lane])||s[3].to[0]!==b||s[3].to[2]!==lane||s[3].to[1]<=low||!same(s[4].to,[b,low,lane])||!same(s[5].to,[b,4,0]))throw Error('Depth-lane separation failed');
  }
  for(let i=0;i<s.length;i++){
   if(i&&!same(s[i-1].to,s[i].from))throw Error('Disconnected route');
   const [x,y,z]=s[i].from,[X,Y,Z]=s[i].to;
   if(s[i].kind==='descending-ramp'){if(y-Y!==Math.abs(X-x)+Math.abs(Z-z)||(p.strategy==='height-bands'&&(y>r.band[1]||Y<r.band[0]))||s[i].steps!==y-Y)throw Error('Invalid descending ramp');}
   else if(x!==X||z!==Z||Math.abs(Y-y)!==s[i].steps||(s[i].kind==='powered-up'?Y<y:Y>y))throw Error('Invalid shaft');
  }
  if(s[1].to[2]<=0||s[2].from[2]!==s[2].to[2]||s[3].from[2]<=0)throw Error('Interior not away from shafts');
  edgeFrom.set(r.from,r.to);
 }
 // Every original destination must be recovered after walking only newly
 // inserted passive merges. No hidden unwired outputs or fan-in routing.
 for(let i=0;i<cpu.initial.length;i++)for(let j=0;j<3;j++){
  let to=edgeFrom.get(KEY('s'+i,'o',j)),steps=0;
  while(to&&byId.get(p.ports[to].module).kind==='merge'){if(++steps>p.modules.length)throw Error('Merge cycle');to=edgeFrom.get(byId.get(p.ports[to].module).outputs[0]);}
  const dst=cpu.wire[i*3+j],expected=dst>=0?KEY('s'+(dst>>1),'i',dst&1):KEY('exit'+(-dst),'i',0);
  if(to!==expected)throw Error('Lowered route changed fixed destination');
 }
 return true;
}
