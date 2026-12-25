import {Adder3Machine,adder3Blueprint as p} from './adder3-engine.mjs';
import {AdderScene3D} from './adder3-scene.mjs';
import {RoomAssembly3D} from './crystal-room-3d.mjs';
import {canonicalRoomPosition} from './room-topology.mjs';
const $=s=>document.getElementById(s),fmt=n=>n.toLocaleString('en-US');
let mode3d='lattice',m=new Adder3Machine(3,5),playing=false,follow=true,lower=true,pinned=null,models=true,modelView=null,carry=0,last=performance.now(),error=null;
const scene=new AdderScene3D($('adder-scene'),p,(s)=>{playing=false;follow=false;pinned=s;$('scene-follow').setAttribute('aria-pressed','false');show();});
const roleIds=['B','X','C','H','D','S0','S1'],rolenames=['Barrel','Sorter','Control phase','Helper phase','Data lever','Arm 0','Arm 1'];
for(const id of ['a','b'])for(let n=0;n<8;n++)$(id).add(new Option(n,n));$('a').value=3;$('b').value=5;
const els=[],digits=[];
for(let i=0;i<3;i++){const c=p.cells[i],d=document.createElement('div');d.className='digit';d.innerHTML='<h3>Digit '+i+' <span>34 switches</span></h3><div class="sites"></div>';const grid=d.querySelector('.sites');digits.push(d);
 for(let s=c.begin;s<c.end;s++){const b=document.createElement('button');b.className='site';b.dataset.site=s;b.title=p.names[s];b.innerHTML='<span>'+s+'</span><span class="mini">'+roleIds.map(()=>'<i></i>').join('')+'</span>';b.onclick=()=>{playing=false;follow=false;pinned=s;show();};grid.append(b);els[s]={button:b,mini:[...b.querySelectorAll('i')]};}
 $('digits').append(d);}
const digitsOf=(v,width)=>Array.from({length:width},(_,i)=>v>>(width-i-1)&1);
const binary=(v,width)=>digitsOf(v,width).map(b=>'<span class="'+(b?'one':'')+'">'+b+'</span>').join('');
const cursorName=x=>x<0?x===-2?'carry 0':x===-3?'carry 1':'FAULT': '#'+(x>>1)+' / '+(x&1?'L':'S');
function load(){playing=false;carry=0;error=null;m=new Adder3Machine(+$('a').value,+$('b').value);pinned=null;follow=true;show();}
function show(){
 const r=m.result(),active=m.active,s=follow||pinned===null?active:pinned,end=m.done;
 $('a-bits').innerHTML=binary(m.a,3);$('b-bits').innerHTML=binary(m.b,3);
 $('sum').textContent=r?r.value:'—';$('result-bits').innerHTML=r?binary(r.value,4):'<span>·</span>'.repeat(4);
 $('state').textContent=error?'FAULT':end?'Carry '+r.carry:playing?'Running':m.contacts?'Paused':'Ready';$('hops').textContent=fmt(m.hops);$('contacts').textContent=fmt(m.contacts);$('debt').textContent=m.pending?'In flight':fmt(m.native.debt);
 $('play').textContent=playing?'Ⅱ Pause':'▶ Play';for(const id of ['play','step','hop','finish'])$(id).disabled=end||!!error;$('follow').setAttribute('aria-pressed',String(follow));
 for(let i=0;i<els.length;i++){const x=els[i],room=m.room(i),isControl=i===active&&!end,isHelper=m.event?.site===i&&(m.event.who==='helper'||m.event.who==='both');x.button.className='site '+(m.bits[i]?'bit1 ':'')+(isControl?'active ':'')+(isHelper?'helper ':'')+(!follow&&i===s?'pinned':'');x.button.querySelector('.mini').hidden=!lower;const cr=isControl?canonicalRoomPosition(room.control,'control'):null,hr=canonicalRoomPosition(room.helper,'helper');for(let j=0;j<7;j++){const role=roleIds[j];x.mini[j].className=(role===cr?'c ':'')+(role===hr&&isHelper?'h ':'')+((role==='D'&&room.bit||role==='C'&&room.cPhase||role==='H'&&room.hPhase)?'on':'');}}
 const room=m.room(s),c=canonicalRoomPosition(room.control,'control'),h=canonicalRoomPosition(room.helper,'helper');
 $('room-title').textContent='Room #'+s;$('entry').textContent=end?'Terminal '+cursorName(m.cursor):'Control inlet '+cursorName(m.cursor);
 $('room-state').replaceChildren(...roleIds.map((role,i)=>{const div=document.createElement('div');div.className='part '+(s===active&&!end&&role===c?'control ':'')+(role===h?'helper':'');const v=role==='D'?room.bit:role==='C'?room.cPhase:role==='H'?room.hPhase:null;div.innerHTML='<strong>'+role+(v===null?'':' · '+v)+'</strong>'+rolenames[i];return div;}));
 $('event').textContent=error??(m.event?'Last real contact: #'+m.event.site+' · '+m.event.part+' · '+m.event.who+(m.event.idle?' (returning helper)':''):'Ready at '+cursorName(m.cursor))+ (m.last?' · Last completed wire #'+m.last.site+' → '+cursorName(m.last.next):'');
 $('wires').replaceChildren(...[0,1,2].map(o=>{const dest=p.wire[3*s+o],b=document.createElement('button');b.textContent=(o===2?'L exit':'old '+o)+' → '+cursorName(dest);if(m.last?.site===s&&m.last.out===o)b.className='actual';b.disabled=dest<0;b.onclick=()=>{playing=false;follow=false;pinned=dest>>1;show();};return b;}));
 if(mode3d==='room'&&modelView){modelView.enabled=true;modelView.update(s,room,m.event?.site===s?m.event:null,models,false);}else{scene.update(m,s);$('scene-follow').setAttribute('aria-pressed',String(scene.follow));}
}
function advance(n,hop=false){try{for(let i=0;i<n&&!m.done;i++)hop?m.stepHop():m.stepContact();if(m.done)playing=false;}catch(e){error=e.message;playing=false;}show();}
$('a').onchange=$('b').onchange=load;$('reset').onclick=load;$('play').onclick=()=>{playing=!playing;carry=0;show();};$('step').onclick=()=>{playing=false;advance(1);};$('hop').onclick=()=>{playing=false;advance(1,true);};$('finish').onclick=()=>{playing=false;advance(10000);};$('follow').onclick=()=>{follow=!follow;pinned=m.active;if(modelView)modelView.setFollow(follow);show();};
$('ideal').onclick=()=>{lower=false;$('ideal').setAttribute('aria-pressed','true');$('native').setAttribute('aria-pressed','false');show();};$('native').onclick=()=>{lower=true;$('native').setAttribute('aria-pressed','true');$('ideal').setAttribute('aria-pressed','false');show();};
function setView(mode){
 mode3d=mode;const room=mode==='room';$('adder-scene').hidden=room;$('room-canvas').hidden=!room;$('room-model-tools').hidden=!room;
 for(const [id,k] of [['all-3d','lattice'],['all-models','models'],['room-3d','room'],['top-3d','top']])$(id).setAttribute('aria-pressed',String(k===mode));
 if(room){if(!modelView){modelView=new RoomAssembly3D($('room-canvas'),$('model-info'));modelView.onManualFocus=()=>{follow=false;pinned=m.active;modelView.setFollow(false);$('scene-follow').setAttribute('aria-pressed','false');};}modelView.enabled=true;modelView.setFollow(scene.follow);$('scene-note').textContent='Selected room: source part models, not fitted or connected. No placeholder shafts or diagonal tracks.';}
 else{if(modelView)modelView.enabled=false;scene.top=mode==='top';scene.shapes=mode==='models';$('scene-note').textContent=mode==='models'?'Same 714 logical leaf IDs; simplified part silhouettes appear when zoomed in. Not stock placement.':'Every cell is an actual conditional primitive ID. Logical placement, not a stock VTech track assembly. Tap a cell to inspect, then choose Room models.';}
 show();
}
$('all-3d').onclick=()=>setView('lattice');$('all-models').onclick=()=>setView('models');$('room-3d').onclick=()=>setView('room');$('top-3d').onclick=()=>setView('top');
$('scene-follow').onclick=()=>{if(mode3d==='room'){follow=true;pinned=null;modelView.setFollow(!modelView.following);scene.follow=modelView.following;}else{scene.setFollow(!scene.follow);if(scene.follow){follow=true;pinned=null;}}$('scene-follow').setAttribute('aria-pressed',String(scene.follow));show();};
$('scene-overview').onclick=()=>{scene.overview();if(mode3d==='room'){modelView.reset();} $('scene-follow').setAttribute('aria-pressed','false');show();};
$('scene-in').onclick=()=>mode3d==='room'?modelView.changeZoom(1.3):scene.changeZoom(1.3);$('scene-out').onclick=()=>mode3d==='room'?modelView.changeZoom(1/1.3):scene.changeZoom(1/1.3);
$('wire-overlay').onchange=()=>{scene.wires=$('wire-overlay').checked;scene.draw();};
$('models').onclick=()=>{models=true;$('models').setAttribute('aria-pressed','true');$('voxels').setAttribute('aria-pressed','false');show();};$('voxels').onclick=()=>{models=false;$('voxels').setAttribute('aria-pressed','true');$('models').setAttribute('aria-pressed','false');show();};$('overview').onclick=()=>{$('scene-overview').click();};
new ResizeObserver(()=>{if(mode3d==='room')modelView?.draw();else scene.draw();}).observe($('adder-scene').parentElement);
function tick(now){const dt=Math.min(.1,(now-last)/1000);last=now;if(playing){carry+=dt*+$('speed').value;const n=Math.floor(carry);if(n){carry-=n;advance(n);}}requestAnimationFrame(tick);}
show();requestAnimationFrame(tick);
