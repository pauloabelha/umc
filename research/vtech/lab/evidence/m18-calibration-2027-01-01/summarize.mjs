import {readFileSync} from 'node:fs';
import {gunzipSync} from 'node:zlib';
const file=process.argv[2]??new URL('./receipts.jsonl.gz',import.meta.url);
const bytes=readFileSync(file);
const rows=(bytes[0]===31?gunzipSync(bytes):bytes).toString().trim().split('\n').map(JSON.parse);
const vec=(r,i)=>{const e=r.pairOutputs[i].exit;return [...e.position.map(x=>x*0.04),...e.velocityMps,...e.spinRadPerSecond,(e.tick-r.secondAdmission)/960];};
const fit=(vs)=>vs[0].map((_,i)=>[Math.min(...vs.map(v=>v[i])),Math.max(...vs.map(v=>v[i]))]);
const inside=(v,b)=>v.every((x,i)=>x>=b[i][0]&&x<=b[i][1]);
const groups={};
for(const order of ['BC','CB']){
 const d=rows.filter(r=>r.order===order&&r.split==='development'&&r.outcome==='pass');
 const h=rows.filter(r=>r.order===order&&r.split==='holdout'&&r.outcome==='pass');
 const boxes=[0,1].map(i=>fit(d.map(r=>vec(r,i))));
 const ready=fit(d.map(r=>[(r.ready-r.secondAdmission)/960]))[0];
 const pairReadyLag=h.map(r=>(r.ready-r.both)/960);
 groups[order]={development:d.length,holdout:h.length,boxes,coveragePerType:[0,1].map(i=>h.filter(r=>inside(vec(r,i),boxes[i])).length),jointCoverage:h.filter(r=>[0,1].every(i=>inside(vec(r,i),boxes[i]))).length,readySeconds:ready,readyCoverage:h.filter(r=>inside([(r.ready-r.secondAdmission)/960],[ready])).length,readyLagSeconds:[Math.min(...pairReadyLag),Math.max(...pairReadyLag)]};
}
const probe=rows.filter(x=>x.split==='same-type probe').map(x=>({order:x.order,pair:x.pair,held:x.held,outcome:x.outcome,outlets:x.pairOutputs?.filter(o=>o.exit?.correct).length??0}));
console.log(JSON.stringify({total:rows.length,pass:rows.filter(r=>r.outcome==='pass').length,groups,probe,components:['x_m','y_m','z_m','vx_mps','vy_mps','vz_mps','wx_radps','wy_radps','wz_radps','seconds_since_second_admission']},null,2));
