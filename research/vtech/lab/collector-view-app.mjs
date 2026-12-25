import threeBitModel from './collector-source-pattern-housing-plan.json' with {type:'json'};
import twoBitModel from './collector-adder2-plan.json' with {type:'json'};
const width=Number(document.body.dataset.width??3),placedModel=width===2?twoBitModel:threeBitModel;
const assemblySHA256=width===2?'f038f4fda48eba7e43f595ba9295568ee3cfa22f2a901b5cc75bc61291b469bb':'a63306bcc9e1ff60776b6cc90cf2aa19645b4750f2b648bff632bd0a4521d753';
import {makeCollectorAdder,collectorAdderResult} from './collector-adder-machine.mjs';
import {stockAdderQualification} from './stock-adder-qualification.mjs';
import {auditStockConnections} from './stock-connector-contract.mjs';
import {eventPath,atFraction} from './event-path.mjs';
import {CollectorView} from './collector-view.mjs';
import {CollectorTrace} from './collector-trace.mjs';
const $=id=>document.getElementById(id);let m,playing=false,visits=0,lifts=0,event=null,error=null,last=performance.now(),carry=0,pending=null,qualification=null,trace=new CollectorTrace(width),latestBoundary=null;
for(const id of ['a','b'])for(let n=0;n<2**width;n++)$(id).add(new Option(n,n));$('a').value='3';$('b').value=width===2?'3':'5';
const view=new CollectorView($('model'),id=>{playing=false;$('follow').setAttribute('aria-pressed','false');const p=view.parts.get(id),g=qualification.families.find(f=>f.partIds.includes(id));$('selected').textContent=id+' · '+p.name+' · '+(p.evidence?.scope??'Model geometry; not a measured stock replica.')+' · Open evidence: '+(g?.unresolved.join('; ')??'unidentified');show();});
function load(){m=makeCollectorAdder(+$('a').value,+$('b').value,{plan:placedModel,width});visits=lifts=0;event=error=null;trace=new CollectorTrace(width);latestBoundary=null;playing=false;carry=0;pending=null;view.setAssembly(m.assembly);const manifest=m.assembly.manifest,stock=auditStockConnections(manifest);qualification=stockAdderQualification(m.assembly);$('inventory-count').textContent=manifest.parts.length+' MODEL LEAVES · '+manifest.wires.length+' MATES';$('lift-count').textContent=manifest.parts.filter(p=>p.name==='FerryElevator').length;$('stock-gaps').textContent=(stock.byStatus['requires-junction-evidence']??0)+' rail-to-rail mates lack documented stock junctions; '+(stock.byStatus['capture-not-demonstrated']??0)+' funnel approaches and '+(stock.byStatus['unidentified-component']??0)+' toggle connections are unqualified.';$('stock-audit').textContent=Object.entries(stock.byStatus).map(([k,n])=>n+' '+k.replaceAll('-',' ')).join(' · ')+'. '+qualification.openConnectionFamilies.length+' unresolved pairings. No measured stock fit.';$('selected').textContent='Select a component to inspect its source qualification.';$('follow').setAttribute('aria-pressed','false');renderTrace();show();}
const bits=(s,p,n)=>Array.from({length:n},(_,i)=>s.stateOf(p+(n-i-1))==='right'?'<span class="one">1</span>':'<span>0</span>').join('');
function show(){const r=collectorAdderResult(m,event),s=m.assembly,done=!!event?.halted;$('sum').textContent=r??'—';$('status').textContent=error?'Fault':done?(r===null?'Overflow':'Halted'):pending?(playing?'In flight':'Paused mid-leaf'):playing?'Running':visits?'Paused':'Ready';$('visits').textContent=visits;$('lifts').textContent=lifts;$('bits').innerHTML=bits(s,'s',width+1);$('remaining').innerHTML=bits(s,'b',width);$('event').textContent=error??(pending?'In flight: '+pending.e.component+' / '+pending.e.input+' → '+pending.e.output+' · state not yet committed':event?event.component+' / '+event.input+' → '+event.output+(event.next?' → '+event.next.component+' / '+event.next.port:' · terminal boundary'):'Ready: '+m.assembly.cursor.component+' / '+m.assembly.cursor.port);$('play').textContent=playing?'Ⅱ Pause':'▶ Play';for(const id of ['play','step','finish'])$(id).disabled=done||!!error;}
function advance(n){pending=null;carry=0;const dirty=new Set();try{for(let i=0;i<n&&m.assembly.cursor;i++){event=m.assembly.step();const r=trace.append(event);if(r.boundary)latestBoundary=r.boundary;dirty.add(event.component);visits++;if(view.parts.get(event.component).name==='FerryElevator')lifts++;}if(event?.halted)playing=false;view.update(event,dirty);}catch(e){error=e.message;playing=false;}renderTrace();show();}
$('a').onchange=$('b').onchange=$('reset').onclick=load;$('play').onclick=()=>{playing=!playing;show();};$('step').onclick=()=>{playing=false;advance(1);};$('finish').onclick=()=>{playing=false;advance(1000);};
for(const id of ['models','lattice'])$(id).onclick=()=>{view.view(id);for(const k of ['models','lattice'])$(k).setAttribute('aria-pressed',String(k===id));};
$('follow').onclick=()=>{view.setFollow(!view.follow);$('follow').setAttribute('aria-pressed',String(view.follow));};$('overview').onclick=()=>{view.overview();$('follow').setAttribute('aria-pressed','false');};$('top').onclick=()=>view.top();$('zoom-in').onclick=()=>view.zoom(.78);$('zoom-out').onclick=()=>view.zoom(1.28);
const textValue=x=>x===undefined||x===null?'—':typeof x==='object'?JSON.stringify(x):String(x);
function renderTrace(){
 $('trace-count').textContent=trace.length+' committed visits';
 $('trace-boundary').textContent=latestBoundary??'Awaiting first boundary';
 const only=$('trace-filter').value==='boundary';
 const list=$('trace-list');list.replaceChildren();
 const records=trace.tail(40,only);
 if(!records.length){const li=document.createElement('li');li.textContent='No completed visits yet.';list.append(li);}
 for(const r of records){
  const li=document.createElement('li');li.className=r.boundary?'trace-row trace-macro':'trace-row';
  const head=document.createElement('div');head.className='trace-head';
  const seq=document.createElement('span');seq.className='trace-seq';seq.textContent='#'+String(r.visit).padStart(4,'0');
  const name=document.createElement('b');name.textContent=r.component+' / '+r.input+' → '+r.output;
  head.append(seq,name);
  if(r.boundary){const tag=document.createElement('span');tag.className='trace-tag';tag.textContent=r.boundary;head.append(tag);}
  const sub=document.createElement('div');sub.className='trace-detail';sub.textContent='state '+textValue(r.before)+' → '+textValue(r.after)+' · '+(r.next?'next '+r.next.component+'/'+r.next.port:'terminal exit');
  li.append(head,sub);list.append(li);
 }
 $('export-trace').disabled=!trace.length;
}
$('trace-filter').onchange=renderTrace;
$('export-trace').onclick=()=>{
 const data={format:'umc-collector-trace-v1',scope:'deterministic component model; not physical events',width,assemblySHA256,inputs:{a:+$('a').value,b:+$('b').value},events:trace.snapshot()};
 const href=URL.createObjectURL(new Blob([JSON.stringify(data,null,2)],{type:'application/json'}));
 const a=document.createElement('a');a.href=href;a.download='umc-adder-trace.json';a.click();setTimeout(()=>URL.revokeObjectURL(href),3000);
};
function tick(now){
 const dt=Math.min(.15,(now-last)/1000);last=now;
 if(playing){
  const rate=+$('speed').value;carry+=dt*rate;
  if(rate>=60){const n=Math.floor(carry);if(n){const rem=carry-n;advance(n);carry=rem;}}
  else if(m.assembly.cursor){
   if(!pending){const e=m.assembly.peek();pending={e,path:eventPath(view.parts.get(e.component),e)};show();}
   if(carry>=1){const rem=carry-1;advance(1);carry=rem;}
   else if(pending.path){view.markPoint(pending.e,atFraction(pending.path,carry),carry);}
  }
 }
 requestAnimationFrame(tick);
}
load();requestAnimationFrame(tick);
