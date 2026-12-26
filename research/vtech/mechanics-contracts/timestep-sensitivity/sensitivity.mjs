import {makeExperiment} from './src/simulator/catalog.js';
import {physicalWorld} from './src/backends/physical.js';
import fs from 'node:fs';
const denominator=Number(process.argv[2]);
if (![480,1920,3840].includes(denominator)) throw Error("unsupported frozen timestep");
const dt=1/denominator;
let cases=[];
for(const x of [86,88,90,92,94])for(const pose of ['left','right'])cases.push({x,y:73,z:5,r:11,pose,kind:'nominal'});

const angle=s=>2*Math.atan2(s.mechanisms[0].rotation[2],s.mechanisms[0].rotation[3]);
function read(w,s,k){
  return {k,time:s.time,p:s.position,v:s.velocity,spin:s.angularVelocity,angle:angle(s),omega:s.mechanisms[0].angularVelocity[2],contacts:w.allContacts(s.id),manifolds:w.rockerManifolds(s.id)};
}
let rows=[];
for(const c of cases){
  const e=makeExperiment({component:'t-gate',scale:1,initialState:c.pose});
  e.marble.position=[c.x,c.y,c.z].map(v=>v/1000);e.marble.radius=c.r/1000;
  const w=await physicalWorld(e.circuit,{timestep:dt});w.addMarble(e.marble);e.resetObservation(0);
  const initial=c.pose==='left'?-.4:.4;
  let prev=w.snapshot(e.marble.id),prior=read(w,prev,0),recording=false,records=[],event=null;
  try{
    for(let k=1;k<=2*denominator;k++){
      w.step();const s=w.snapshot(e.marble.id),a=read(w,s,k);
      if(!recording && ((a.contacts['gate/rocker']?.solver??0)>0 || a.manifolds.some(m=>m.contacts.some(c=>c.normalImpulse>0)))){
        recording=true; records.push(prior);
      }
      if(recording)records.push(a);
      event=e.observe(prev,s);prev=s;prior=a;if(event)break;
    }
  }finally{w.dispose();}
  const positive=(a,threshold)=>a.manifolds.filter(m=>m.contacts.some(p=>p.normalImpulse>threshold));
  const first=records.find(a=>positive(a,0).length), robust=records.find(a=>positive(a,1e-8).length);
  const firstSolver=records.find(a=>(a.contacts['gate/rocker']?.solver??0)>0);
  const departure=records.find(a=>Math.abs(a.angle-initial)>.01);
  const zero=records.find(a=>Math.sign(initial)*a.angle<=0);
  const firstBoard=records.find(a=>positive(a,0).some(m=>m.piece.pieceIndex===0));
  rows.push({case:c,firstSolver:firstSolver?.k??null,firstPositive:first?.k??null,firstRobust:robust?.k??null,firstPieces:first?positive(first,0).map(m=>m.piece.pieceIndex):[],firstBoard:firstBoard?.k??null,departure:departure?.k??null,zero:zero?.k??null,event:event?{status:event.status,output:event.output,time:event.time}:null,records});
}
fs.writeFileSync('impulses-'+denominator+'.json',JSON.stringify({denominator,rows})+'\n');
console.log(JSON.stringify({cases:rows.length,firstPieceCounts:rows.reduce((o,r)=>(o[r.firstPieces.join(',')]=(o[r.firstPieces.join(',')]??0)+1,o),{}),correct:rows.filter(r=>r.event?.status==='exited'&&r.event.output===r.case.pose).length,departed:rows.filter(r=>r.departure!==null).length,crossed:rows.filter(r=>r.zero!==null).length},null,2));
