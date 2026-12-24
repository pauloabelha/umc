import {compileMarbleC,EXAMPLES} from './marblec.mjs';
import {assemble,encodeProgram,wordView,OP,format} from './assemblyc.mjs';
import {makeCPU,loadCPUImage,BitCPU,HALT} from './bit-cpu.mjs';
import {LatticeIndex,drawTop} from './top-lattice.mjs';
import {lowerToLattice} from './vtech-layout.mjs';
const $=id=>document.getElementById(id);
let cpu,hardware,hardwareGeneration=0,compileStatus='No image loaded';
let compilation,m,playing=false,history=[],stable=null,program=null,loadedData=0,lastEvent=null,plan=null,routeMap=null,latticeIndex=null,transfer=null,pending=false,cellMode=false,seen=new Set(),variables={};
const windowTiles=Array.from({length:64},()=>{const t=document.createElement('span');$('site-window').append(t);return t;});
function capacityGates(){
 const g=$('capacity-gates'),rows=[['Source / ROM',compileStatus],['Ideal CPU',hardware.toLocaleString()+' fixed S/L sites'],['Board fit',plan?boardFit():'Not checked'],['Physical execution','Blocked: stock shared-switch and transport contracts unqualified']];
 g.replaceChildren(...rows.map(([k,v])=>{const d=document.createElement('div'),a=document.createElement('span'),b=document.createElement('b');a.textContent=k;b.textContent=v;d.append(a,b);return d;}));
}
function boardFit(){
 const box=['x','y','z'].map(k=>Number($('board-'+k).value));if(!box.every(x=>Number.isSafeInteger(x)&&x>0))return 'Enter positive integer cells';
 if(!plan)return 'Not checked';return plan.stats.bounds.every((n,i)=>n<=box[i])?'Centreline fits; clearance unverified':'Centreline exceeds selected box';
}
function updateBoard(){ $('board-fit').textContent=plan?boardFit():'Generate a layout to check centreline fit.';capacityGates();}
function controls(enabled){for(const id of ['run','step','insn','layout','cell-mode'])$(id).disabled=!enabled;}
function clearExecution(){
 playing=false;m=null;compilation=null;program=null;plan=null;routeMap=null;latticeIndex=null;transfer=null;pending=false;cellMode=false;seen.clear();history=[];lastEvent=null;stable=null;variables={};
 for(const id of ['metrics','bits','vars','cursor','boundary','trace','rom-bits','route-view'])$(id).replaceChildren();
 for(const id of ['cell-step','finish-transfer','cell-seek','download-plan'])$(id).disabled=true;
 $('cell-mode').checked=false;$('top-canvas').getContext('2d').clearRect(0,0,340,340);
 $('physical-route').textContent='Run a switch crossing and generate the plan to inspect its route.';
 $('cell-position').textContent='Generate the conditional plan and execute a crossing.';$('layout-stats').textContent='No layout loaded.';$('allocation').textContent='No image loaded.';controls(false);
}
function selectHardware(){
 clearExecution();const generation=++hardwareGeneration;cpu=makeCPU({slots:Number($('hardware-slots').value)});hardware=cpu.initial.length;
 $('hardware-scope').textContent='4 data bits · '+cpu.slots+' program words.';
 $('rom-format').textContent=format(cpu).map(([f,w])=>f+' '+w+'b').join(' · ')+' · display MSB first per field; stored LSB first';
 $('fingerprint').textContent='Fixed wire SHA-256: calculating…';
 crypto.subtle?.digest('SHA-256',new Uint8Array(cpu.wire.buffer)).then(buf=>{if(generation===hardwareGeneration)$('fingerprint').textContent='Fixed wire SHA-256: '+Array.from(new Uint8Array(buf),v=>v.toString(16).padStart(2,'0')).join('');}).catch(()=>{});
 compileStatus='No image loaded';updateBoard();
}
function load(p,data,vars){const rom=encodeProgram(cpu,p),bits=loadCPUImage(cpu,rom,data);m=new BitCPU(cpu,bits);program=p;loadedData=data;variables=vars;playing=false;history=[];lastEvent=null;transfer=null;pending=false;seen.clear();stable=m.observe();$('rom-bits').replaceChildren(...p.map((w,i)=>{const d=document.createElement('div');d.textContent=String(i).padStart(2,'0')+'  '+wordView(cpu,w)+'  '+Object.keys(OP)[w.op];return d}));$('error').textContent='';compileStatus='Fits selected ROM';controls(true);capacityGates();render();}
function compile(){clearExecution();try{const c=compileMarbleC($('source').value,cpu);compilation=c;$('asm').value=c.assembly;$('initial-data').value=c.initialData;$('allocation').textContent=c.allocatedBits+'/4 RAM bits · '+c.words+'/'+cpu.slots+' ROM words · compiled MarbleC';load(c.program,c.initialData,c.variables);}catch(e){playing=false;compileStatus='Rejected: '+e.message;$('error').textContent=e.message;updateBoard();}}
function loadMarbly(){clearExecution();try{const p=assemble(cpu,$('asm').value),data=Number($('initial-data').value);$('allocation').textContent='Marbly source loaded directly · '+cpu.slots+' ROM slots';load(p,data,{});}catch(e){playing=false;compileStatus='Rejected: '+e.message;$('error').textContent=e.message;updateBoard();}}
function settleBoundary(){if(m.cursor===HALT||m.pcByEntry.has(m.cursor))stable=m.observe();if(m.cursor<0)playing=false;}
function finishTransfer(){if(transfer){transfer.seek(transfer.total);pending=false;settleBoundary();}}
function tick(){
 if(pending){transfer.advance();if(transfer.done)finishTransfer();return;}
 if(!m||m.cursor<0){playing=false;return;}
 const e=m.step();lastEvent=e;seen.add(e.site);history.unshift(cpu.names[e.site]+' / '+e.entrance+' : '+e.old+' → '+e.bit+' → '+(e.next<0?'EXIT '+e.next:cpu.names[e.next>>1]));if(history.length>22)history.pop();
 if(latticeIndex){transfer=latticeIndex.transfer(e.site,e.out,e.next);pending=cellMode;}
 if(!pending)settleBoundary();
}
function renderTop(){
 if(!transfer)return;const c=transfer.locate();drawTop($('top-canvas'),latticeIndex,c);
 $('cell-position').textContent='Cell (x, elevation, z): ('+c.cell.join(', ')+')\nLeaf: '+(c.owner?.owner??'unresolved interface')+' · '+(c.owner?.kind??'boundary')+'\nTransfer '+c.offset.toLocaleString()+' / '+c.total.toLocaleString()+' lattice steps · '+(pending?'execution awaiting transport': 'inspection of observed primitive output');
 $('cell-seek').disabled=false;$('cell-seek').min=pending?String(c.offset):'0';$('cell-seek').max=String(c.total);$('cell-seek').value=String(c.offset);$('cell-step').disabled=false;$('finish-transfer').disabled=false;
}
function renderRoute(){if(!plan||!lastEvent)return;const r=transfer?plan.routes[transfer.locate().route]:routeMap.get('s'+lastEvent.site+'/o'+lastEvent.out);if(!r)return;$('physical-route').textContent=r.from+' → '+r.to+' · connection '+r.id+'\n'+r.segments.map(s=>s.kind+': ('+s.from.join(', ')+') → ('+s.to.join(', ')+') · '+s.steps.toLocaleString()+' cells').join('\n');
 const pts=[r.segments[0].from,...r.segments.map(s=>s.to)],ext=[0,1,2].map(k=>[Math.min(...pts.map(p=>p[k])),Math.max(...pts.map(p=>p[k]))]),norm=p=>p.map((v,k)=>(v-ext[k][0])/Math.max(1,ext[k][1]-ext[k][0]));
 const proj=p=>{const [x,y,z]=norm(p);return [48+220*x+52*z,153-105*y-24*z];};const svg=$('route-view'),ns='http://www.w3.org/2000/svg';svg.replaceChildren();for(const [i,s] of r.segments.entries()){const [x1,y1]=proj(s.from),[x2,y2]=proj(s.to),line=document.createElementNS(ns,'line');for(const [k,v] of Object.entries({x1,y1,x2,y2,stroke:s.kind==='powered-up'?'#165d93':s.kind==='descending-ramp'?'#b37924':'#426c58','stroke-width':4,'stroke-linecap':'round'}))line.setAttribute(k,v);svg.append(line);}
 for(const [p,color] of [[pts[0],'#e2a62f'],[pts.at(-1),'#386d57']]){const [cx,cy]=proj(p),circle=document.createElementNS(ns,'circle');for(const [k,v] of Object.entries({cx,cy,r:6,fill:color,stroke:'#fff','stroke-width':2}))circle.setAttribute(k,v);svg.append(circle);}}
function render(){if(!m)return;const at=!pending&&(m.cursor===HALT||m.pcByEntry.has(m.cursor));$('metrics').textContent='';for(const [name,value] of [['Hardware sites',hardware],['Fixed wire destinations',cpu.wire.length],['Primitive crossings',m.crossings],['Last completed PC',stable.halt?'HALT':stable.pc]]){const row=document.createElement('div'),key=document.createElement('span'),v=document.createElement('b');key.textContent=name;v.textContent=value;row.append(key,v);$('metrics').append(row);}
 $('bits').replaceChildren(...Array.from({length:4},(_,j)=>{const b=document.createElement('b'),v=(stable.data>>(3-j))&1;b.textContent=v;b.classList.toggle('one',Boolean(v));return b}));
 $('vars').replaceChildren(...Object.entries(variables).map(([n,v])=>{const row=document.createElement('div'),k=document.createElement('span'),x=document.createElement('b');k.textContent=v.type+' '+n;x.textContent=Math.floor(stable.data/2**v.offset)%2**v.width;row.append(k,x);return row}));
 $('cursor').textContent=m.cursor<0?'Terminal exit '+m.cursor:'Next site '+(m.cursor>>1)+' · '+cpu.names[m.cursor>>1]+' / '+(m.cursor&1?'L':'S');
 $('boundary').textContent=pending?'Transport in progress; next switch cannot execute yet.':at?(m.cursor===HALT?'Halted.':'At instruction entry.'):'Within instruction; last stable values shown.';
 Array.from($('rom-bits').children).forEach((el,i)=>el.classList.toggle('selected',i===stable.pc));
 const current=m.cursor>=0?m.cursor>>1:lastEvent?.site??0,start=Math.min(Math.max(0,Math.floor(current/64)*64),hardware-64);windowTiles.forEach((el,j)=>{const i=start+j;el.className=(m.bits[i]?'one ':'')+(i===current?'active ':'')+(seen.has(i)?'visited':'');el.title=i+' '+cpu.names[i]+' · '+m.bits[i]});
 $('trace').replaceChildren(...history.map(x=>{const li=document.createElement('li');li.textContent=x;return li}));renderRoute();renderTop();}
 $('example').onchange=()=>{$('source').value=EXAMPLES[$('example').value];compile()};$('compile').onclick=compile;$('assemble').onclick=loadMarbly;$('run').onclick=()=>{if(m?.cursor>=0||pending)playing=!playing;};$('step').onclick=()=>{playing=false;tick();render();};$('insn').onclick=()=>{playing=false;let steps=0;if(!m)return;if(pending)finishTransfer();do{tick();if(pending)finishTransfer();if(++steps>10000){$('error').textContent='No completed boundary within budget';break;}}while(m.cursor>=0&&!m.pcByEntry.has(m.cursor));render();};
$('layout').onclick=()=>{try{playing=false;plan=lowerToLattice(cpu);routeMap=new Map(plan.routes.map(r=>[r.from,r]));latticeIndex=new LatticeIndex(plan);if(lastEvent)transfer=latticeIndex.transfer(lastEvent.site,lastEvent.out,lastEvent.next);const s=plan.stats;$('layout-stats').textContent=s.switchSites.toLocaleString()+' ideal switches · '+s.merges.toLocaleString()+' passive mergers · '+s.routedConnections.toLocaleString()+' connections. Centreline extent (x, y, z): '+s.bounds.map(v=>v.toLocaleString()).join(' × ')+' cells. This is a deliberately simple existence layout, not optimized or qualified. '+plan.unresolved.join(' · ');$('download-plan').disabled=false;updateBoard();renderRoute();renderTop();}catch(e){$('layout-stats').textContent=e.message;}};
$('download-plan').onclick=()=>{if(!plan)return;const blob=new Blob([JSON.stringify({plan,initialSwitchBits:[...loadCPUImage(cpu,encodeProgram(cpu,program),loadedData)],entry:cpu.entries[0]},null,2)],{type:'application/json'});const u=URL.createObjectURL(blob),a=document.createElement('a');a.href=u;a.download='umc-vtech-conditional-plan.json';a.click();setTimeout(()=>URL.revokeObjectURL(u),1000)};
 $('cell-mode').onchange=()=>{cellMode=$('cell-mode').checked;if(cellMode&&!plan){$('layout').click();cellMode=Boolean(plan);$('cell-mode').checked=cellMode;}if(!cellMode&&pending)finishTransfer();render();};
$('cell-step').onclick=()=>{playing=false;if(transfer){if(!transfer.done){transfer.advance();if(pending&&transfer.done)finishTransfer();}else if(m.cursor>=0)tick();render();}};
$('finish-transfer').onclick=()=>{playing=false;if(pending)finishTransfer();else transfer?.seek(transfer.total);render();};
$('cell-seek').oninput=()=>{playing=false;if(transfer){const v=Number($('cell-seek').value);if(!pending||v>=transfer.offset){transfer.seek(v);if(pending&&transfer.done)finishTransfer();}render();}};
$('hardware-slots').onchange=()=>{selectHardware();compile();};for(const k of ['x','y','z'])$('board-'+k).oninput=updateBoard;selectHardware();$('source').value=EXAMPLES.increment;compile();let last=0;function frame(now){requestAnimationFrame(frame);if(!playing||now-last<40)return;last=now;for(let i=0;i<Number($('speed').value)&&(m.cursor>=0||pending);i++)tick();render();}requestAnimationFrame(frame);window.__marblec={get cpu(){return cpu},get machine(){return m},get compilation(){return compilation},get plan(){return plan},get transfer(){return transfer},get pending(){return pending}};
