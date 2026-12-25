// Marbly-8 RAM: actual 16×8 serial baseline with its exterior cells removed.
// Caller supplies physical B-register entries; no duplicate data bank.
export function appendMarbly8RAM(g,reg,hooks,{address=0,memory=Array(16).fill(0)}={}){
 const k=4,w=8,words=16,nodes=15,contexts=24,A=360,M=128,N=A+M;
 if(!Number.isInteger(address)||address<0||address>=words||memory.length!==words||
   memory.some(v=>!Number.isInteger(v)||v<0||v>=256))throw Error('Invalid RAM initialization');
 const base=g.bits.length,rs=[];
 const bit=(a,i)=>Math.floor(a/2**i)%2;
 for(let r=0;r<N;r++){
  let b=r<A?bit(address,k-1-Math.floor(Math.log2(r%nodes+1))):bit(memory[Math.floor((r-A)/w)],(r-A)%w);
  const rb=g.bits.length;rs.push(rb);
  for(let i=0;i<16;i++)g.part('RAM.'+r+'.'+i,(b?reg.ready1:reg.ready0)[i]);
 }
 const call=(r,op)=>2*rs[r]+reg.entries[op],mem=(a,i)=>A+w*a+i,node=(ctx,h)=>ctx*nodes+h;
 const target=(ctx,a)=>ctx<w?call(mem(a,ctx),0):call(mem(a,Math.floor((ctx-w)/2)),1+(ctx-w)%2);
 const decoder=ctx=>call(node(ctx,0),0);
 // Each physical B operation receives exactly one RAM caller distinct from all CPU callers.
 const reads=Array.from({length:w},(_,i)=>hooks.read(i,decoder(w+2*i),decoder(w+2*i+1)));
 const writes=Array.from({length:w},(_,i)=>[0,1].map(v=>hooks.write(i,v,i+1<w?decoder(i+1):hooks.loadDone)));
 const setExit=Array.from({length:k},(_,d)=>[0,1].map(v=>hooks.setDone(d,v)));
 const first=d=>2**d-1;
 function continuation(r,o){
  if(r<A){
   const ctx=Math.floor(r/nodes),h=r%nodes,d=Math.floor(Math.log2(h+1));
   if(o<2){const ch=2*h+1+o;return ch<nodes?call(node(ctx,ch),0):target(ctx,ch-nodes)}
   const v=o-2;
   return h+1<first(d+1)?call(node(ctx,h+1),1+v):
     ctx+1<contexts?call(node(ctx+1,first(d)),1+v):setExit[d][v];
  }
  const i=(r-A)%w;
  return o<2?writes[i][o]:i+1<w?reads[i+1]:hooks.storeDone;
 }
 for(let r=0;r<N;r++)for(let j=0;j<16;j++)for(let p=0;p<3;p++){
  const v=reg.routes[j][p];g.connect([rs[r]+j,p],v<32?2*rs[r]+v:continuation(r,v-32));
 }
 return {base,sites:16*N,registerCells:N,addrCells:A,memCells:M,rs,readEntries:reads,writeEntries:writes,
   loadEntry:decoder(0),storeEntry:reads[0],setEntries:Array.from({length:k},(_,d)=>[0,1].map(v=>call(node(0,first(d)),1+v))),
   memoryBitSites:Array.from({length:words},(_,a)=>Array.from({length:w},(_,i)=>rs[mem(a,i)])),
   addressBitSites:Array.from({length:A},(_,r)=>rs[r])};
}
