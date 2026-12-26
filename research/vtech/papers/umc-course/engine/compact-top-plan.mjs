// Exact compact top projection of the existing conditional depth-lane layout.
// One integer record per route, not one per traversed cell. State and runtime
// are still owned by the original fixed switch network.
export function compactTopPlan(cpu){
 const n=cpu.initial.length,terminalIds=[...new Set(cpu.wire.filter(v=>v<0))],terminalIndex=new Map(terminalIds.map((v,i)=>[v,i]));
 const sourceN=3*n+1,targetN=2*n+terminalIds.length,head=new Int32Array(targetN).fill(-1),tail=new Int32Array(targetN).fill(-1),next=new Int32Array(sourceN).fill(-1),order=[];
 function queue(src,dst){const target=dst>=0?dst:2*n+terminalIndex.get(dst);if(head[target]<0){head[target]=src;order.push(target);}else next[tail[target]]=src;tail[target]=src;}
 queue(3*n,cpu.entries[0]);for(let i=0;i<3*n;i++)queue(i,cpu.wire[i]);
 const mergerCount=sourceN-order.length,routeN=sourceN+mergerCount,routeForSource=new Int32Array(routeN).fill(-1),srcX=new Int32Array(routeN),dstX=new Int32Array(routeN),continuation=new Int32Array(routeN).fill(-1);
 // Same module order, 4-cell port spacing, 4-cell inter-module gap:
 // switches (5 ports), terminals and launcher (1), merges (3).
 const endSwitch=24*n,launchX=endSwitch+8*terminalIds.length,mergeBase=launchX+8;
 function sourceX(s){if(s<3*n)return 24*Math.floor(s/3)+8+4*(s%3);if(s===3*n)return launchX;return mergeBase+16*(s-sourceN)+8;}
 function targetX(t){return t<2*n?24*Math.floor(t/2)+4*(t%2):endSwitch+8*(t-2*n);}
 let count=0,mergeCount=0,maxSpan=0;
 function link(s,x,cont=-1){const a=sourceX(s);srcX[count]=a;dstX[count]=x;continuation[count]=cont;routeForSource[s]=count;maxSpan=Math.max(maxSpan,Math.abs(x-a));count++;}
 for(const t of order){let q=[];for(let s=head[t];s!==-1;s=next[s])q.push(s);
  while(q.length>1){const level=[];for(let i=0;i<q.length;i+=2){if(i+1===q.length){level.push(q[i]);continue;}const idx=mergeCount++,x=mergeBase+16*idx,output=sourceN+idx;link(q[i],x,output);link(q[i+1],x+4,output);level.push(output);}q=level;}
  link(q[0],targetX(t));
 }
 if(mergeCount!==mergerCount||count!==routeN||routeForSource.some(v=>v<0))throw Error('Incomplete compact lowering');
 const bounds=[mergeBase+16*mergerCount,2*(4*routeN)+maxSpan+9,4*routeN+1];
 function chain(site,out){let src=3*site+out;const result=[];for(let k=0;k<=mergerCount;k++){const id=routeForSource[src];if(id<0)throw Error('Missing source route');result.push(id);const cont=continuation[id];if(cont<0)return result;src=cont;}throw Error('Merge cycle');}
 return {n,mergerCount,routeN,bounds,srcX,dstX,routeForSource,continuation,chain,portX:targetX};
}
// Full top projection compressed into a fixed raster: accumulate all horizontal
// projected runs and vertical projected runs with difference arrays. O(E+WH).
export function topDensity(plan,w,h){
 const horizontal=new Int32Array(h*(w+1)),vertical=new Int32Array(w*(h+1)),x=v=>Math.floor(v*(w-1)/Math.max(1,plan.bounds[0]-1)),y=v=>Math.floor(v*(h-1)/Math.max(1,plan.bounds[2]-1));
 for(let i=0;i<plan.routeN;i++){const a=x(plan.srcX[i]),b=x(plan.dstX[i]),z=y(4*(i+1)),lo=Math.min(a,b),hi=Math.max(a,b);horizontal[z*(w+1)+lo]++;horizontal[z*(w+1)+hi+1]--;for(const col of [a,b]){vertical[col*(h+1)]++;vertical[col*(h+1)+z+1]--;}}
 const counts=new Uint32Array(w*h);for(let j=0;j<h;j++){let s=0;for(let i=0;i<w;i++){s+=horizontal[j*(w+1)+i];counts[j*w+i]=s;}}
 for(let i=0;i<w;i++){let s=0;for(let j=0;j<h;j++){s+=vertical[i*(h+1)+j];counts[j*w+i]+=s;}}
 return counts;
}

// Reconstruct the same seven integer-cell segments as lowerToLattice using
// compact route IDs. A merge is an abstract local boundary: its unqualified
// internal motion is NOT drawn as a rail.
export function connectionSegments(plan,site,out){
 const segments=[];
 const H=plan.bounds[1]-1;
 for(const route of plan.chain(site,out)){
  const a=plan.srcX[route],b=plan.dstX[route],z=4*(route+1),high=H-z,mid=high-1,end=mid-Math.abs(b-a),low=z+4;
  const pts=[[a,0,0],[a,H,0],[a,high,z],[a,mid,z],[b,end,z],[b,low,z],[b,4,0],[b,0,0]];
  const kinds=['powered-up','descending-ramp','gravity-down','descending-ramp','gravity-down','descending-ramp','gravity-down'];
  for(let i=0;i<kinds.length;i++){
   const from=pts[i],to=pts[i+1],steps=Math.max(...from.map((v,j)=>Math.abs(v-to[j])));
   if(steps)segments.push({route,kind:kinds[i],from,to,steps});
  }
 }
 return segments;
}
// Uniform *visual* time per existing segment, not physical elapsed time.
// The integer offset makes every displayed point a member of the actual
// planned segment. Consecutive merge routes have an explicit boundary gap.
export function connectionCursor(segments,progress){
 if(!segments.length)throw Error('Empty connection');
 const q=Math.max(0,Math.min(segments.length,progress*segments.length)),index=Math.min(segments.length-1,Math.floor(q)),s=segments[index],offset=q===segments.length?s.steps:Math.floor((q-index)*s.steps);
 return {index,route:s.route,kind:s.kind,offset,steps:s.steps,cell:s.from.map((v,i)=>v+Math.sign(s.to[i]-v)*offset)};
}
