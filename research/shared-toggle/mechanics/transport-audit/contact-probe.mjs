import {makeExperiment} from './src/simulator/catalog.js';
import {physicalWorld} from './src/backends/physical.js';
const e=makeExperiment({component:'closed-loop'}), w=await physicalWorld(e.circuit,{timestep:1/960});
w.addMarble(e.marble);
let prev=w.snapshot(e.marble.id), lastComponent='elevator';let active=new Set();const contacts=[],transitions=[];
for(let i=0;i<120*960;i++){
 w.step();const cur=w.snapshot(e.marble.id); e.observe(prev,cur);
 const touches=new Set(w.transportContacts(e.marble.id));
 for(const key of touches)if(!active.has(key))contacts.push({id:key,t:cur.time,p:cur.position,v:cur.velocity});
 active=touches;
 if(cur.component!==lastComponent){transitions.push({from:lastComponent,to:cur.component,...cur});lastComponent=cur.component;}
 if(cur.laps===2)break;prev=cur;
}
w.dispose();
console.log(JSON.stringify({contacts,transitions}));
