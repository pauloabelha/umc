import {rippleDynamics} from './ripple.mjs';
const levels={rise:[2.15,2.35,2.55],forward:[2.6,2.85,3.1],rim:[.80,1.0,1.2],hole:[.205,.23,.255],top:[3.92,4.10,4.28]};
function* grid(entries,p={}){if(!entries.length){yield p;return;}const [[k,vs],...tail]=entries;for(const v of vs)yield*grid(tail,{...p,[k]:v});}
// Carry case only for exploratory search. Independent full truth-table and
// repeated drops are reserved for the candidate validation.
for(const p of grid(Object.entries(levels))){const rows=[];for(const [op,w] of [['inc',1],['inc',3],['dec',0],['dec',2]]){const s=await rippleDynamics(w,op,p);s.drop();for(let i=0;i<6500&&!s.ready;i++)s.step();const e=s.events.at(-1),expected=(w+(op==='inc'?1:3))%4;rows.push({op,w,word:s.word,ready:s.ready,pass:s.ready&&s.word===expected&&e?.exit.site===1&&e.exit.out===(expected>>1),ticks:s.ticks,crossings:s.crossings,ball:s.ball});s.dispose();if(!rows.at(-1).pass)break;}console.log(JSON.stringify({p,rows,pass:rows.length===4&&rows.every(x=>x.pass)}));}
