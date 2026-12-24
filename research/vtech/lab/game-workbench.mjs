import {makeCPU,loadCPUImage,BitCPU,HALT} from './bit-cpu.mjs';
import {compileMarbleGame,marbleGameSource} from './marblec-game.mjs';
import {encodeProgram,assemble,OP} from './assemblyc.mjs';
import {INPUT,TURN,STATUS} from './cpu-tic-tac-toe.mjs';
import {compactTopPlan,topDensity} from './compact-top-plan.mjs';
const $=id=>document.getElementById(id);
const cpu=makeCPU({dataBits:32,slots:128,strategy:'shared-alu'}),compiled=compileMarbleGame(cpu);
let initial=null;const cols=512,rows=Math.ceil(cpu.initial.length/cols);
let plan=null,machine,selected=null,playing=false,busy=false,completed=null,pc=0,moveStart=0,last=null,trace=[],lastHighlighted=-1,zoom=1,focus=0;
const board=Array.from({length:9},(_,i)=>{const b=document.createElement('button');b.className='square';b.innerHTML='<small>'+String(i+1)+'</small><span></span>';b.setAttribute('aria-label','Select square '+(i+1));b.disabled=true;b.onclick=()=>play(i);$('game-board').append(b);return b;});
const instructions=compiled.program.map((w,i)=>{const d=document.createElement('div');const name=Object.keys(OP)[w.op];d.textContent=String(i).padStart(3,'0')+'   '+name+(w.op===OP.HALT?'':w.op===OP.JMP?' '+w.lo:' '+w.addr+', '+w.lo+', '+w.hi);$('game-asm').append(d);return d;});
$('game-source').textContent=marbleGameSource();
$('game-sites').textContent=cpu.initial.length.toLocaleString();$('game-wires').textContent=cpu.wire.length.toLocaleString();
$('map-size').textContent=cols+' × '+rows+' indexed sites';
const raster=document.createElement('canvas');raster.width=cols;raster.height=rows;
const rc=raster.getContext('2d'),img=rc.createImageData(cols,rows),rgba=new Uint32Array(img.data.buffer);
const littleEndian=new Uint8Array(new Uint32Array([1]).buffer)[0]===1;
function color(r,g,b){return littleEndian?(0xff000000|(b<<16)|(g<<8)|r)>>>0:((r<<24)|(g<<16)|(b<<8)|255)>>>0;}
const pale=color(220,226,217),green=color(56,107,89),empty=color(241,241,232);
let dirtyMin=rows,dirtyMax=-1;
function setPixel(i){rgba[i]=machine.bits[i]?green:pale;const y=Math.floor(i/cols);dirtyMin=Math.min(y,dirtyMin);dirtyMax=Math.max(y,dirtyMax);}
function flushRaster(){if(dirtyMax<dirtyMin)return;rc.putImageData(img,0,0,0,dirtyMin,cols,dirtyMax-dirtyMin+1);dirtyMin=rows;dirtyMax=-1;}
function resetRaster(){rgba.fill(empty);for(let i=0;i<machine.bits.length;i++)setPixel(i);dirtyMin=0;dirtyMax=rows-1;flushRaster();}
function resize(){const wrap=$('map-wrap'),w=Math.max(1,Math.floor(wrap.clientWidth*devicePixelRatio)),h=Math.max(1,Math.floor(wrap.clientHeight*devicePixelRatio));for(const id of ['map','cursor-map']){const c=$(id);if(c.width!==w||c.height!==h){c.width=w;c.height=h;}}}
function drawMap(){
 if(!machine)return;resize();flushRaster();const c=$('map'),ctx=c.getContext('2d'),o=$('cursor-map'),ov=o.getContext('2d');
 const active=(busy&&machine.cursor>=0)?machine.cursor>>1:null,point=active??focus;if($('game-follow').checked&&active!==null)focus=active;
 const cx=focus%cols,cy=Math.floor(focus/cols),sw=cols/zoom,sh=rows/zoom,sx=Math.max(0,Math.min(cols-sw,cx-sw/2)),sy=Math.max(0,Math.min(rows-sh,cy-sh/2));
 ctx.imageSmoothingEnabled=false;ctx.drawImage(raster,sx,sy,sw,sh,0,0,c.width,c.height);ov.clearRect(0,0,o.width,o.height);
 if(active!==null){const x=(point%cols+.5-sx)*o.width/sw,y=(Math.floor(point/cols)+.5-sy)*o.height/sh;if(x>=0&&x<o.width&&y>=0&&y<o.height){ov.beginPath();ov.arc(x,y,Math.max(4,4*devicePixelRatio),0,2*Math.PI);ov.fillStyle='#e1a33b';ov.fill();ov.strokeStyle='#fffdf8';ov.lineWidth=1.5*devicePixelRatio;ov.stroke();}}
}
function buildProjection(){
 plan=compactTopPlan(cpu);const c=$('layout-map'),ctx=c.getContext('2d'),w=c.width,h=c.height,counts=topDensity(plan,w,h),image=ctx.createImageData(w,h);let max=0;for(const v of counts)max=Math.max(max,v);
 const scale=Math.log1p(max)||1;
 for(let i=0;i<counts.length;i++){const v=Math.log1p(counts[i])/scale;image.data.set([Math.round(242-131*v),Math.round(243-79*v),Math.round(235-103*v),255],i*4);}
 ctx.putImageData(image,0,0);$('layout-extent').textContent=plan.bounds.map(n=>n.toLocaleString()).join(' × ')+' cells (x, elevation, z) · '+plan.routeN.toLocaleString()+' explicit routes · stock fit unverified.';
}
function drawProjection(){
 if(!plan)return;const c=$('layout-cursor'),ctx=c.getContext('2d'),x=n=>n*(c.width-1)/Math.max(1,plan.bounds[0]-1),z=n=>n*(c.height-1)/Math.max(1,plan.bounds[2]-1);ctx.clearRect(0,0,c.width,c.height);
 if(last){ctx.strokeStyle='#d78b20';ctx.lineWidth=2.5;for(const r of plan.chain(last.site,last.out)){const a=x(plan.srcX[r]),b=x(plan.dstX[r]),lane=z(4*(r+1));ctx.beginPath();ctx.moveTo(a,0);ctx.lineTo(a,lane);ctx.lineTo(b,lane);ctx.lineTo(b,0);ctx.stroke();}}
 if(machine.cursor>=0){const pos=x(plan.portX(machine.cursor));ctx.fillStyle='#e1a33b';ctx.beginPath();ctx.arc(pos,5,4,0,2*Math.PI);ctx.fill();}
}
const value=(data,i)=>Math.floor(data/2**i)%2;
function status(data){if(value(data,STATUS.X))return 'X wins';if(value(data,STATUS.O))return 'O wins';if(value(data,STATUS.draw))return 'Draw';return (value(data,STATUS.invalid)?'Occupied square · ':'')+(value(data,TURN)?'O':'X')+' to move · marble waiting';}
function terminal(data){return Boolean(value(data,STATUS.X)||value(data,STATUS.O)||value(data,STATUS.draw));}
function reset(){machine=new BitCPU(cpu,initial);selected=null;busy=false;playing=false;completed=machine.observe();pc=0;moveStart=0;last=null;trace=[];focus=0;resetRaster();render();}
function play(square){
 if(!machine||busy||terminal(completed.data)||!Number.isInteger(square)||square<0||square>8)return;
 // External input is only the four paired latches, at a stopped boundary.
 // The CPU performs all validation, placement, win detection and turn change.
 for(const [j,bit] of INPUT.entries()){
  const i=cpu.copies['D'+bit][0],v=(square>>j)&1;machine.bits[i]=v;machine.bits[i+1]=v;setPixel(i);setPixel(i+1);
 }
 machine.cursor=cpu.entries[0];pc=0;selected=square;busy=true;playing=true;moveStart=machine.crossings;trace=[];render();
}
function tick(){
 if(!busy)return;const e=machine.step();if(!e){playing=false;busy=false;return;}
 setPixel(e.site);last=e;
 trace.unshift(e.site.toString().padStart(6,'0')+' / '+e.entrance+' : '+e.old+' → '+e.bit+' → '+(e.next<0?'EXIT '+e.next:e.next>>1));if(trace.length>24)trace.pop();
 if(machine.cursor===HALT){completed=machine.observe();busy=false;playing=false;}
 else if(machine.cursor<0){busy=false;playing=false;}
 else if(machine.pcByEntry.has(machine.cursor))pc=machine.pcByEntry.get(machine.cursor);
}
function render(){
 const data=completed.data;
 for(const [i,b] of board.entries()){const mark=value(data,i)?'X':value(data,i+9)?'O':'';b.querySelector('span').textContent=mark;b.dataset.mark=mark;b.classList.toggle('sel',selected===i&&busy);b.disabled=busy||terminal(data);}
 $('game-status').textContent=busy?(playing?'Computing move…':'Paused inside move'):(machine.cursor<0&&machine.cursor!==HALT?'Unexpected terminal · failed':status(data));
 $('game-pause').textContent=playing?'Pause':'Resume';for(const id of ['game-pause','game-step','game-instruction'])$(id).disabled=!busy;
 $('game-crossings').textContent=machine.crossings.toLocaleString();$('game-move-count').textContent=(machine.crossings-moveStart).toLocaleString();$('game-pc').textContent=machine.cursor===HALT?'HALT':String(pc);
 if(lastHighlighted!==pc){if(lastHighlighted>=0)instructions[lastHighlighted].classList.remove('active');instructions[pc].classList.add('active');$('game-asm').scrollTop=Math.max(0,instructions[pc].offsetTop-instructions[0].offsetTop-70);lastHighlighted=pc;}
 $('game-site').textContent=machine.cursor>=0?'Next: '+cpu.names[machine.cursor>>1]+' / '+(machine.cursor&1?'L':'S'):'Control token at terminal';
 $('game-wire').textContent=last?last.site+' → '+(last.next<0?'exit':last.next>>1):'—';
 $('game-trace').replaceChildren(...trace.map(t=>{const li=document.createElement('li');li.textContent=t;return li;}));drawMap();drawProjection();
}
for(const id of ['game-reset','game-pause','game-step','game-instruction'])$(id).disabled=true;
$('compile-umc').onclick=()=>{
 $('compile-umc').disabled=true;$('build-state').textContent='Building the exact fixed-wire map…';
 // Yield to the browser before building both compressed projections.
 requestAnimationFrame(()=>setTimeout(()=>{try{
  const program=assemble(cpu,compiled.assembly),rom=encodeProgram(cpu,program);initial=loadCPUImage(cpu,rom,0);buildProjection();reset();$('game-reset').disabled=false;
  $('build-state').textContent='128 Marbly words loaded into fixed ROM; circuit map ready.';
 }catch(e){$('build-state').textContent='Build rejected: '+e.message;}finally{$('compile-umc').disabled=false;}},0));
};
$('game-reset').onclick=()=>{if(machine)reset();};$('game-pause').onclick=()=>{if(busy){playing=!playing;render();}};$('game-step').onclick=()=>{playing=false;tick();render();};
$('game-instruction').onclick=()=>{playing=false;if(busy){do{tick();}while(busy&&!machine.pcByEntry.has(machine.cursor));render();}};
$('game-zoom').oninput=()=>{zoom=Number($('game-zoom').value);drawMap();};$('game-overview').onclick=()=>{zoom=1;$('game-zoom').value='1';drawMap();};
$('map').onclick=e=>{if($('game-follow').checked||zoom!==1)return;const r=e.currentTarget.getBoundingClientRect(),x=Math.floor((e.clientX-r.left)*cols/r.width),y=Math.floor((e.clientY-r.top)*rows/r.height);focus=Math.min(cpu.initial.length-1,y*cols+x);drawMap();};
window.addEventListener('resize',()=>drawMap());let t=0;
function frame(now){requestAnimationFrame(frame);if(!busy||!playing)return;const setting=$('game-speed').value,interval=setting==='slow'?1000:40;if(now-t<interval)return;t=now;const rate=setting==='slow'?1:Number(setting);if(setting==='1'){playing=false;tick();}else for(let i=0;i<rate&&busy;i++)tick();render();}
$('game-status').textContent='Compile Marbly to start';instructions[0].classList.add('active');requestAnimationFrame(frame);window.__gameWorkbench={cpu,compiled,get machine(){return machine},get busy(){return busy},get playing(){return playing},get completed(){return completed},get pc(){return pc},get plan(){return plan}};
