import {makeCPU,loadCPUImage,BitCPU,HALT} from './bit-cpu.mjs';
import {OneBarrelNet,compareCrossing,equalBits} from './one-barrel-net.mjs';
import {captureCheckpoint,zoomInstruction} from './umc-zoom.mjs';
import {compileMarbleGame,marbleGameSource} from './marblec-game.mjs';
import {encodeProgram,assemble,OP} from './assemblyc.mjs';
import {INPUT,TURN,STATUS} from './cpu-tic-tac-toe.mjs';
import {compactTopPlan,topDensity,connectionSegments,connectionCursor} from './compact-top-plan.mjs';
const $=id=>document.getElementById(id);
const cpu=makeCPU({dataBits:32,slots:128,strategy:'shared-alu'}),compiled=compileMarbleGame(cpu),source=marbleGameSource();
let initial=null,lower=null,activeCheckpoint=null,lastCompletedCheckpoint=null,zoomReport=null,lowerFailure=null;const cols=512,rows=Math.ceil(cpu.initial.length/cols);
let plan=null,machine,selected=null,playing=false,busy=false,completed=null,pc=0,moveStart=0,last=null,trace=[],lastHighlighted=-1,zoom=1,focus=0,transfer=null,finishFast=false,lastBoundary=null;
const board=Array.from({length:9},(_,i)=>{const b=document.createElement('button');b.className='square';b.innerHTML='<small>'+String(i+1)+'</small><span></span>';b.setAttribute('aria-label','Select square '+(i+1));b.disabled=true;b.onclick=()=>play(i);$('game-board').append(b);return b;});
const instructions=compiled.program.map((w,i)=>{const d=document.createElement('div');const name=Object.keys(OP)[w.op];d.textContent=String(i).padStart(3,'0')+'   '+name+(w.op===OP.HALT?'':w.op===OP.JMP?' '+w.lo:' '+w.addr+', '+w.lo+', '+w.hi);$('game-asm').append(d);return d;});
$('game-source').textContent=source;
$('game-sites').textContent=cpu.initial.length.toLocaleString();$('game-wires').textContent=cpu.wire.length.toLocaleString();
$('map-size').textContent=cols+' × '+rows+' indexed sites';
const raster=document.createElement('canvas');raster.width=cols;raster.height=rows;
const rc=raster.getContext('2d'),img=rc.createImageData(cols,rows),rgba=new Uint32Array(img.data.buffer);
const littleEndian=new Uint8Array(new Uint32Array([1]).buffer)[0]===1;
function color(r,g,b){return littleEndian?(0xff000000|(b<<16)|(g<<8)|r)>>>0:((r<<24)|(g<<16)|(b<<8)|255)>>>0;}
const pale=color(220,230,214),green=color(49,94,84),empty=color(247,242,233);
let dirtyMin=rows,dirtyMax=-1;
function setPixel(i){rgba[i]=machine.bits[i]?green:pale;const y=Math.floor(i/cols);dirtyMin=Math.min(y,dirtyMin);dirtyMax=Math.max(y,dirtyMax);}
function flushRaster(){if(dirtyMax<dirtyMin)return;rc.putImageData(img,0,0,0,dirtyMin,cols,dirtyMax-dirtyMin+1);dirtyMin=rows;dirtyMax=-1;}
function resetRaster(){rgba.fill(empty);for(let i=0;i<machine.bits.length;i++)setPixel(i);dirtyMin=0;dirtyMax=rows-1;flushRaster();}
function resize(){const wrap=$('map-wrap'),w=Math.max(1,Math.floor(wrap.clientWidth*devicePixelRatio)),h=Math.max(1,Math.floor(wrap.clientHeight*devicePixelRatio));for(const id of ['map','cursor-map']){const c=$(id);if(c.width!==w||c.height!==h){c.width=w;c.height=h;}}}
function drawMap(){
 if(!machine)return;resize();flushRaster();const c=$('map'),ctx=c.getContext('2d'),o=$('cursor-map'),ov=o.getContext('2d');
 const active=(busy&&transfer)?last.site:(busy&&machine.cursor>=0)?machine.cursor>>1:null,point=active??focus;if($('game-follow').checked&&active!==null)focus=active;
 const cx=focus%cols,cy=Math.floor(focus/cols),sw=cols/zoom,sh=rows/zoom,sx=Math.max(0,Math.min(cols-sw,cx-sw/2)),sy=Math.max(0,Math.min(rows-sh,cy-sh/2));
 ctx.imageSmoothingEnabled=false;ctx.drawImage(raster,sx,sy,sw,sh,0,0,c.width,c.height);ov.clearRect(0,0,o.width,o.height);
 if(active!==null){const x=(point%cols+.5-sx)*o.width/sw,y=(Math.floor(point/cols)+.5-sy)*o.height/sh;if(x>=0&&x<o.width&&y>=0&&y<o.height){ov.beginPath();ov.arc(x,y,Math.max(4,4*devicePixelRatio),0,2*Math.PI);ov.fillStyle='#c48a30';ov.fill();ov.strokeStyle='#fffcf5';ov.lineWidth=1.5*devicePixelRatio;ov.stroke();}}
}
function buildProjection(){
 plan=compactTopPlan(cpu);const c=$('layout-map'),ctx=c.getContext('2d'),w=c.width,h=c.height,counts=topDensity(plan,w,h),image=ctx.createImageData(w,h);let max=0;for(const v of counts)max=Math.max(max,v);
 const scale=Math.log1p(max)||1;
 for(let i=0;i<counts.length;i++){const v=Math.log1p(counts[i])/scale;image.data.set([Math.round(242-131*v),Math.round(243-79*v),Math.round(235-103*v),255],i*4);}
 ctx.putImageData(image,0,0);$('layout-extent').textContent=plan.bounds.map(n=>n.toLocaleString()).join(' × ')+' cells (x, elevation, z) · '+plan.routeN.toLocaleString()+' explicit routes · stock fit unverified.';
}
function drawConnectionDetail(){
 const c=$('connection-detail'),ctx=c.getContext('2d');ctx.clearRect(0,0,c.width,c.height);
 if(!last||!plan){ctx.font='14px sans-serif';ctx.fillStyle='#60766a';ctx.fillText('Select a game move to inspect its connection.',20,28);return;}
 const chain=plan.chain(last.site,last.out),xs=chain.flatMap(r=>[plan.srcX[r],plan.dstX[r]]),min=Math.min(...xs),max=Math.max(...xs),maxZ=Math.max(...chain.map(r=>4*(r+1))),x=n=>25+(n-min)/Math.max(1,max-min)*(c.width-105),z=n=>22+n/Math.max(1,maxZ)*(c.height-47);
 ctx.strokeStyle='#b17b2a';ctx.lineWidth=2;for(const r of chain){const a=x(plan.srcX[r]),b=x(plan.dstX[r]),lane=z(4*(r+1));ctx.beginPath();ctx.moveTo(a,z(0));ctx.lineTo(a,lane);ctx.lineTo(b,lane);ctx.lineTo(b,z(0));ctx.stroke();}
 if(transfer){const cur=connectionCursor(transfer.segments,transfer.progress),[px,py,pz]=cur.cell;
  ctx.fillStyle='#c48a30';ctx.strokeStyle='#fffcf5';ctx.beginPath();ctx.arc(x(px),z(pz),6,0,2*Math.PI);ctx.fill();ctx.stroke();
  const gaugeX=c.width-45,gaugeTop=22,gaugeBottom=c.height-25,gy=gaugeBottom-py/(plan.bounds[1]-1)*(gaugeBottom-gaugeTop);
  ctx.strokeStyle='#416b57';ctx.lineWidth=2;ctx.beginPath();ctx.moveTo(gaugeX,gaugeTop);ctx.lineTo(gaugeX,gaugeBottom);ctx.stroke();ctx.fillStyle='#df8d32';ctx.beginPath();ctx.arc(gaugeX,gy,5,0,2*Math.PI);ctx.fill();
  ctx.font='12px sans-serif';ctx.fillStyle='#546b60';ctx.fillText('Up',gaugeX-9,15);ctx.fillText('0',gaugeX-3,c.height-8);
 }
 ctx.font='12px sans-serif';ctx.fillStyle='#546b60';ctx.fillText('Zoomed x–z route · compressed axes',25,c.height-8);
}
function drawProjection(){
 if(!plan)return;drawConnectionDetail();const c=$('layout-cursor'),ctx=c.getContext('2d'),x=n=>n*(c.width-1)/Math.max(1,plan.bounds[0]-1),z=n=>n*(c.height-1)/Math.max(1,plan.bounds[2]-1);ctx.clearRect(0,0,c.width,c.height);
 if(last){ctx.strokeStyle='#d78b20';ctx.lineWidth=2.5;for(const r of plan.chain(last.site,last.out)){const a=x(plan.srcX[r]),b=x(plan.dstX[r]),lane=z(4*(r+1));ctx.beginPath();ctx.moveTo(a,0);ctx.lineTo(a,lane);ctx.lineTo(b,lane);ctx.lineTo(b,0);ctx.stroke();}}
 if(transfer){
  const cursor=connectionCursor(transfer.segments,transfer.progress),[px,py,pz]=cursor.cell;
  ctx.fillStyle='#c48a30';ctx.beginPath();ctx.arc(x(px),Math.max(4,z(pz)),5,0,2*Math.PI);ctx.fill();ctx.strokeStyle='#fffcf5';ctx.lineWidth=1.5;ctx.stroke();
  $('route-progress').textContent='Crossing '+machine.crossings.toLocaleString()+' · route '+cursor.route+' · '+cursor.kind+' · cell ('+cursor.cell.map(n=>n.toLocaleString()).join(', ')+') · '+Math.round(transfer.progress*100)+'% · compressed time';
 }else if(machine.cursor>=0){const pos=x(plan.portX(machine.cursor));ctx.fillStyle='#c48a30';ctx.beginPath();ctx.arc(pos,5,4,0,2*Math.PI);ctx.fill();}
}
const value=(data,i)=>Math.floor(data/2**i)%2;
function status(data){if(value(data,STATUS.X))return 'X wins';if(value(data,STATUS.O))return 'O wins';if(value(data,STATUS.draw))return 'Draw';return (value(data,STATUS.invalid)?'Occupied square · ':'')+(value(data,TURN)?'O':'X')+' to move · marble waiting';}
function terminal(data){return Boolean(value(data,STATUS.X)||value(data,STATUS.O)||value(data,STATUS.draw));}
function reset(){machine=new BitCPU(cpu,initial);lower=new OneBarrelNet(cpu.wire,initial,cpu.entries[0]);activeCheckpoint=null;lastCompletedCheckpoint=null;zoomReport=null;lowerFailure=null;$('zoom-status').textContent='Play a move, then pause to inspect the active instruction.';$('zoom-contacts').replaceChildren();$('zoom-schedules').textContent='';selected=null;busy=false;playing=false;completed=machine.observe();lastBoundary=completed;pc=0;moveStart=0;last=null;trace=[];focus=0;transfer=null;finishFast=false;$('route-progress').textContent='Compressed visual time; actual route cells, not physical timing.';resetRaster();render();}
function play(square){
 if(!machine||lowerFailure||busy||terminal(completed.data)||!Number.isInteger(square)||square<0||square>8)return;
 // External input is only the four paired latches, at a stopped boundary.
 // The CPU performs all validation, placement, win detection and turn change.
 for(const [j,bit] of INPUT.entries()){
  const i=cpu.copies['D'+bit][0],v=(square>>j)&1;machine.bits[i]=v;machine.bits[i+1]=v;lower.externalBit(i,v);lower.externalBit(i+1,v);setPixel(i);setPixel(i+1);
 }
 machine.cursor=cpu.entries[0];lower.externalLaunch(cpu.entries[0]);activeCheckpoint=captureCheckpoint(machine,lower);lastBoundary=machine.observe();transfer=null;finishFast=false;pc=0;selected=square;busy=true;playing=true;moveStart=machine.crossings;trace=[];render();
}
function assertLowerBoundary(){if(lower.cursor!==machine.cursor||!equalBits(lower.bits,machine.bits))throw Error('Full retained-memory disagreement');}
function settleCrossing(){
 try{
 if(machine.cursor===HALT){assertLowerBoundary();lastCompletedCheckpoint=activeCheckpoint;activeCheckpoint=null;completed=machine.observe();lastBoundary=completed;busy=false;playing=false;finishFast=false;}
 else if(machine.cursor<0){busy=false;playing=false;finishFast=false;}
 else if(machine.pcByEntry.has(machine.cursor)){assertLowerBoundary();lastCompletedCheckpoint=activeCheckpoint;activeCheckpoint=captureCheckpoint(machine,lower);pc=machine.pcByEntry.get(machine.cursor);lastBoundary=machine.observe();}
 }catch(err){lowerFailure=err.message;playing=false;busy=false;finishFast=false;}
}
function tick(watch=false,autoContinue=false){
 if(!busy||transfer)return;const e=machine.step();if(!e){playing=false;busy=false;return;}
 try{compareCrossing(e,lower.step());}catch(err){lowerFailure=err.message;playing=false;busy=false;finishFast=false;render();return;}
 setPixel(e.site);last=e;
 trace.unshift(e.site.toString().padStart(6,'0')+' / '+e.entrance+' : '+e.old+' → '+e.bit+' → '+(e.next<0?'EXIT '+e.next:e.next>>1));if(trace.length>24)trace.pop();
 if(watch){transfer={segments:connectionSegments(plan,e.site,e.out),progress:0,elapsed:0,at:null,autoContinue};playing=true;return;}
 settleCrossing();
}
function finishConnection(resume=false){if(!transfer)return;const cursor=connectionCursor(transfer.segments,1);$('route-progress').textContent='Crossing '+machine.crossings.toLocaleString()+' complete · final planned port ('+cursor.cell.map(n=>n.toLocaleString()).join(', ')+')';transfer=null;playing=false;settleCrossing();if(resume&&busy)playing=true;}
function render(){
 const data=completed.data;
 for(const [i,b] of board.entries()){const mark=value(data,i)?'X':value(data,i+9)?'O':'';b.querySelector('span').textContent=mark;b.dataset.mark=mark;b.setAttribute('aria-label','Square '+(i+1)+(mark?', '+mark:', empty'));b.classList.toggle('sel',selected===i&&busy);b.disabled=Boolean(lowerFailure)||busy||terminal(data);}
 const statusText=lowerFailure?'VTech-Net refinement failure: '+lowerFailure:busy?(transfer?(playing?'Following connection…':'Paused on connection'):(playing?'Computing move…':'Paused inside move')):(machine.cursor<0&&machine.cursor!==HALT?'Unexpected terminal · failed':status(data));if($('game-status').textContent!==statusText)$('game-status').textContent=statusText;
 $('zoom-instruction').disabled=Boolean(lowerFailure)||playing||!((activeCheckpoint??lastCompletedCheckpoint));
 $('zoom-live').textContent=lower?lower.calls.toLocaleString()+' calls · '+lower.contacts.toLocaleString()+' executed contacts · '+lower.debt+' owed helper contacts':'Not initialized';
 $('game-pause').textContent=playing?'Pause':'Resume';for(const id of ['game-pause','finish-move'])$(id).disabled=!busy;for(const id of ['game-step','game-instruction','watch-connection'])$(id).disabled=!busy||Boolean(transfer);$('finish-connection').disabled=!transfer;
 $('game-crossings').textContent=machine.crossings.toLocaleString();$('game-move-count').textContent=(machine.crossings-moveStart).toLocaleString();$('game-pc').textContent=!transfer&&machine.cursor===HALT?'HALT':String(pc);
 if(lastHighlighted!==pc){if(lastHighlighted>=0)instructions[lastHighlighted].classList.remove('active');instructions[pc].classList.add('active');$('game-asm').scrollTop=Math.max(0,instructions[pc].offsetTop-instructions[0].offsetTop-70);lastHighlighted=pc;}
 $('game-site').textContent=transfer?'In connection from '+cpu.names[last.site]:machine.cursor>=0?'Next: '+cpu.names[machine.cursor>>1]+' / '+(machine.cursor&1?'L':'S'):'Control token at terminal';
 $('game-wire').textContent=last?last.site+' → '+(last.next<0?'exit':last.next>>1):'—';
 const src=source,origins=compiled.origins[pc]??[];
 const snippet=span=>{const line=src.slice(0,span.start).split('\n').length;return 'L'+line+' ['+span.start+','+span.end+') '+src.slice(span.start,span.end).replace(/\s+/g,' ').slice(0,100);};
 const sourceText=origins.length?origins.map(snippet).join('\n'):'Implicit HALT or unused ROM';if($('source-origins').textContent!==sourceText)$('source-origins').textContent=sourceText;
 const brief=origins.length?'PC '+pc+' · source '+origins.length+' possible span'+(origins.length===1?'':'s')+' · '+snippet(origins[0]):'PC '+pc+' · implicit HALT or unused ROM';if($('live-source-origin').textContent!==brief)$('live-source-origin').textContent=brief;
 if(lastBoundary){const stateText=(lastBoundary.halt?'HALT':'PC '+lastBoundary.pc)+' · '+Object.entries(compiled.variables).map(([k,v])=>k+'='+Math.floor(lastBoundary.data/2**v.offset)%2**v.width).join(' ')+(busy&&(!machine.pcByEntry.has(machine.cursor)||transfer)?' · intermediate traversal; current raw switches below':'');if($('source-state').textContent!==stateText)$('source-state').textContent=stateText;}
 
 $('game-trace').replaceChildren(...trace.map(t=>{const li=document.createElement('li');li.textContent=t;return li;}));drawMap();drawProjection();
}
$('zoom-instruction').disabled=true;
$('zoom-instruction').onclick=()=>{
 const checkpoint=activeCheckpoint??lastCompletedCheckpoint;
 if(!checkpoint||playing||lowerFailure)return;
 try{
  zoomReport=zoomInstruction(cpu,checkpoint);
  const first=zoomReport.runs[0],target=first.terminal?'HALT':'PC '+first.targetPC;
  $('zoom-status').textContent='PASS · PC '+zoomReport.sourcePC+' → '+target+' · '+first.crossings+' switch calls · '+first.retainedBits.toLocaleString()+' retained bits checked on each of '+zoomReport.runs.length+' schedules. Live state unchanged.';
  $('zoom-schedules').textContent=zoomReport.runs.map(r=>r.schedule.priority+'/'+r.schedule.idle+' · '+r.contacts+' executed + '+r.endDebt+' owed = '+r.baseCost+' required + '+r.startDebt+' initially owed').join('\n');
  const list=$('zoom-contacts');list.replaceChildren();
  for(const r of zoomReport.runs){
   const heading=document.createElement('li');heading.textContent=r.schedule.priority+'/'+r.schedule.idle+' · first crossing and any preceding residual returns';heading.className='zoom-schedule';list.append(heading);
   for(const e of r.firstRoom){const li=document.createElement('li');li.textContent=cpu.names[e.site]+' · '+e.part+' · '+e.who+' · '+e.before.control+'/'+e.before.helper+' → '+e.room.control+'/'+e.room.helper+' · data '+e.before.bit+' → '+e.room.bit;list.append(li);}
  }
 }catch(err){zoomReport=null;$('zoom-status').textContent='FAIL · '+err.message;$('zoom-schedules').textContent='';$('zoom-contacts').replaceChildren();}
};
for(const id of ['game-reset','game-pause','game-step','game-instruction','watch-connection','finish-connection','finish-move'])$(id).disabled=true;
$('compile-umc').onclick=()=>{
 $('compile-umc').disabled=true;$('build-state').textContent='Building the exact fixed-wire map…';
 // Yield to the browser before building both compressed projections.
 requestAnimationFrame(()=>setTimeout(()=>{try{
  const program=assemble(cpu,compiled.assembly),rom=encodeProgram(cpu,program);initial=loadCPUImage(cpu,rom,0);buildProjection();reset();$('game-reset').disabled=false;
  $('build-state').textContent='128 Marbly words loaded into fixed ROM; circuit map ready.';
 }catch(e){$('build-state').textContent='Build rejected: '+e.message;}finally{$('compile-umc').disabled=false;}},0));
};
$('game-reset').onclick=()=>{if(machine)reset();};$('game-pause').onclick=()=>{if(busy){playing=!playing;if(transfer)transfer.at=null;render();}};$('game-step').onclick=()=>{playing=false;finishFast=false;tick();render();};
$('game-instruction').onclick=()=>{playing=false;finishFast=false;if(busy&&!transfer){do{tick();}while(busy&&!machine.pcByEntry.has(machine.cursor));render();}};
$('watch-connection').onclick=()=>{if(busy&&!transfer){playing=false;finishFast=false;tick(true);render();}};
$('finish-connection').onclick=()=>{finishConnection();render();};
$('finish-move').onclick=()=>{if(!busy)return;if(transfer)finishConnection();if(busy){finishFast=true;playing=true;render();}};
$('game-zoom').oninput=()=>{zoom=Number($('game-zoom').value);drawMap();};$('game-overview').onclick=()=>{zoom=1;$('game-zoom').value='1';drawMap();};
$('map').onclick=e=>{if($('game-follow').checked||zoom!==1)return;const r=e.currentTarget.getBoundingClientRect(),x=Math.floor((e.clientX-r.left)*cols/r.width),y=Math.floor((e.clientY-r.top)*rows/r.height);focus=Math.min(cpu.initial.length-1,y*cols+x);drawMap();};
window.addEventListener('resize',()=>drawMap());let t=0;
function frame(now){
 requestAnimationFrame(frame);if(!busy||!playing)return;
 if(transfer){
  if(transfer.at===null)transfer.at=now;
  transfer.elapsed+=(now-transfer.at)*routeSpeeds[Number($('route-speed').value)];transfer.at=now;
  // Equal compressed viewing time per route segment, with no claim of
  // physical speed. Bound total visual time to a useful 3–7 seconds.
  const duration=Math.min(7000,Math.max(3000,transfer.segments.length*260));
  transfer.progress=Math.min(1,transfer.elapsed/duration);
  if(transfer.progress===1)finishConnection(transfer.autoContinue&&$('game-speed').value==='flow');
  render();return;
 }
 const setting=finishFast?'16384':$('game-speed').value,interval=setting==='slow'?1000:40;if(now-t<interval)return;t=now;
 if(setting==='watch'||setting==='flow'){tick(true,setting==='flow');render();return;}
 const rate=setting==='slow'?1:Number(setting);if(setting==='1'){playing=false;tick();}else for(let i=0;i<rate&&busy;i++)tick();render();
}
function selectCircuitView(kind){
 const stock=kind==='vtech';$('umc-planned').hidden=stock;$('vtech-blocked').hidden=!stock;
 $('view-umc').setAttribute('aria-pressed',String(!stock));$('view-vtech').setAttribute('aria-pressed',String(stock));
 if(!stock&&machine)drawProjection();
}
$('view-umc').onclick=()=>selectCircuitView('umc');
$('view-vtech').onclick=()=>selectCircuitView('vtech');
const routeSpeeds=[.25,.5,1,2,4];
$('route-speed').oninput=()=>{$('route-speed-value').textContent=routeSpeeds[Number($('route-speed').value)]+'×';};
$('game-status').textContent='Compile Marbly to start';instructions[0].classList.add('active');requestAnimationFrame(frame);window.__gameWorkbench={cpu,compiled,pause(){if(machine&&busy){playing=false;if(transfer)transfer.at=null;render();}},get machine(){return machine},get lowerSnapshot(){return lower?.snapshot()},get zoomReport(){return zoomReport},get busy(){return busy},get playing(){return playing},get completed(){return completed},get pc(){return pc},get plan(){return plan},get transfer(){return transfer},get routeCursor(){return transfer?connectionCursor(transfer.segments,transfer.progress):null}};
