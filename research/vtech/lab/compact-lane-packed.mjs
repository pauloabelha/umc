// Packed offline experiment. Exactly the same original merger topology and
// padded interval model; never allocate per-cell or object-per-segment geometry.
import {compactTopPlan} from './compact-top-plan.mjs';

class MinHeap {
 constructor(size, less) { this.items=new Int32Array(size);this.n=0;this.less=less; }
 peek(){return this.items[0];}
 push(v){const a=this.items;let i=this.n++;while(i>0){const p=(i-1)>>1;if(!this.less(v,a[p]))break;a[i]=a[p];i=p;}a[i]=v;}
 pop(){if(!this.n)throw Error('Empty heap');const a=this.items,out=a[0],v=a[--this.n];if(this.n){let i=0;while(2*i+1<this.n){let c=2*i+1;if(c+1<this.n&&this.less(a[c+1],a[c]))c++;if(!this.less(a[c],v))break;a[i]=a[c];i=c;}a[i]=v;}return out;}
}

export function allocateLanes(srcX,dstX){
 const R=srcX.length;if(dstX.length!==R||!R)throw Error('Missing interval');
 const lo=new Int32Array(R),hi=new Int32Array(R),ids=new Int32Array(R),lane=new Int32Array(R);let maxSpan=0;
 for(let i=0;i<R;i++){ids[i]=i;lo[i]=Math.min(srcX[i],dstX[i]);hi[i]=Math.max(srcX[i],dstX[i]);maxSpan=Math.max(maxSpan,hi[i]-lo[i]);}
 ids.sort((a,b)=>lo[a]-lo[b]||a-b);
 const ends=new Int32Array(R);
 const active=new MinHeap(R,(a,b)=>ends[a]<ends[b]||(ends[a]===ends[b]&&a<b));
 const free=new MinHeap(R,(a,b)=>a<b);let lanes=0;
 // Release ALL compatible lanes, then take the smallest ID: identical to
 // sorted first-fit, including ties. Endpoints are half-open after padding.
 for(const i of ids){
  while(active.n&&ends[active.peek()]+4<=lo[i])free.push(active.pop());
  const k=free.n?free.pop():lanes++;
  ends[k]=hi[i];lane[i]=4*(k+1);active.push(k);
 }
 return {lane,lanes,maxSpan};
}

export function packedLanes(cpu,{order='rcm'}={}){
 if(!['original','rcm'].includes(order))throw Error('Unsupported order');
 const orig=compactTopPlan(cpu),n=orig.n,R=orig.routeN;
 const terms=[...new Set(cpu.wire.filter(v=>v<0))].length;
 const terminalEnd=24*n+8*(terms+1),M=n+terms+1+orig.mergerCount;
 const moduleOf=x=>x<24*n?Math.floor(x/24):x<terminalEnd?n+Math.floor((x-24*n)/8):n+terms+1+Math.floor((x-terminalEnd)/16);
 const size=i=>i<n?24:i<n+terms+1?8:16;
 const base=i=>i<n?24*i:i<n+terms+1?24*n+8*(i-n):terminalEnd+16*(i-n-terms-1);
 const rawDegree=new Int32Array(M);
 for(let i=0;i<R;i++){const a=moduleOf(orig.srcX[i]),b=moduleOf(orig.dstX[i]);if(a!==b){rawDegree[a]++;rawDegree[b]++;}}
 const offsets=new Int32Array(M+1);for(let i=0;i<M;i++)offsets[i+1]=offsets[i]+rawDegree[i];
 const neighbors=new Int32Array(offsets[M]),cursor=offsets.slice(0,M);
 for(let i=0;i<R;i++){const a=moduleOf(orig.srcX[i]),b=moduleOf(orig.dstX[i]);if(a!==b){neighbors[cursor[a]++]=b;neighbors[cursor[b]++]=a;}}
 // Sort and deduplicate within each CSR row (same undirected set as orderCM).
 const degree=new Int32Array(M);
 for(let i=0;i<M;i++){const row=neighbors.subarray(offsets[i],offsets[i+1]);row.sort();let j=0;for(const x of row)if(j===0||row[j-1]!==x)row[j++]=x;degree[i]=j;}
 const rootOrder=Int32Array.from({length:M},(_,i)=>i);
 const byDegree=(a,b)=>degree[a]-degree[b]||a-b;
 let placement=rootOrder;
 if(order==='rcm'){
  rootOrder.sort(byDegree);const seen=new Uint8Array(M),bfs=new Int32Array(M);let filled=0;
  for(const root of rootOrder){if(seen[root])continue;let read=filled;seen[root]=1;bfs[filled++]=root;
   while(read<filled){const v=bfs[read++],row=neighbors.subarray(offsets[v],offsets[v]+degree[v]);row.sort(byDegree);for(const w of row)if(!seen[w]){seen[w]=1;bfs[filled++]=w;}}
  }
  if(filled!==M)throw Error('Incomplete placement');placement=bfs.reverse();
 }
 const newBase=new Int32Array(M);let width=0;
 for(const i of placement){newBase[i]=width;width+=size(i);}
 const translate=x=>{const i=moduleOf(x);return newBase[i]+x-base(i);};
 const srcX=orig.srcX.map(translate),dstX=orig.dstX.map(translate),{lane,lanes,maxSpan}=allocateLanes(srcX,dstX);
 const depth=4*lanes,H=2*depth+maxSpan+8;
 return {...orig,srcX,dstX,lane,lanes,maxSpan,placement,bounds:[width,H+1,depth+1],
  portX:t=>translate(orig.portX(t)),physicalReady:false};
}
