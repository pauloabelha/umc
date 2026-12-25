import * as THREE from 'three';
import {OrbitControls} from 'three/addons/controls/OrbitControls.js';
import {CrystalMachine,regions} from './crystal-engine.mjs';
import {OPCODES} from './marbly8.mjs';
import {parked,roomStart} from './one-barrel-net.mjs';
import reg from './register-cell.json';
import source from './programs/fibonacci.marbly?raw';

const $=id=>document.getElementById(id),fmt=n=>n.toLocaleString('en-US'),m=new CrystalMachine(reg,source);
const {cpu,layout}=m,zero=new THREE.Color('#E2E8F0'),one=new THREE.Color('#2563EB'),hot=new THREE.Color('#FF5500');
const wp=s=>new THREE.Vector3(layout.cells[3*s]-31.5,layout.cells[3*s+1]*2.0-18,layout.cells[3*s+2]-15.5);
const topCanvas=$('topview'),canvas=$('crystal'),ctx=topCanvas.getContext('2d');
let renderer,scene,camera,orbit,mesh,marker,route,light,topMode=false,slate=false,selected=null,microIndex=0,playing=false,carry=0,lastTime=performance.now(),dirty=new Set();
const rates=[1,10,100,1000,10000],obj=new THREE.Object3D(),color=new THREE.Color();
function shade(s){color.copy(m.bits[s]?one:zero);if(m.hits[s])color.lerp(hot,Math.min(.65,.12*Math.log2(1+m.hits[s])));return color;}
function build3d(){
 try{
  renderer=new THREE.WebGLRenderer({canvas,antialias:true,alpha:false,powerPreference:'high-performance'});
  renderer.setPixelRatio(Math.min(devicePixelRatio,1.75));renderer.setClearColor('#e8e9e5');
  scene=new THREE.Scene();camera=new THREE.PerspectiveCamera(42,1,.1,800);camera.position.set(95,75,105);
  orbit=new OrbitControls(camera,canvas);orbit.enableDamping=true;orbit.dampingFactor=.1;orbit.target.set(0,0,0);orbit.minDistance=18;orbit.maxDistance=350;
  scene.add(new THREE.HemisphereLight('#ffffff','#9fa8ad',2.6));light=new THREE.DirectionalLight('#fff5df',3);light.position.set(-20,60,30);scene.add(light);
  // Instancing: one immutable matrix and live color per unique ideal switch.
  mesh=new THREE.InstancedMesh(new THREE.BoxGeometry(.83,.83,.83),new THREE.MeshStandardMaterial({roughness:.46,metalness:.02}),cpu.sites);
  for(let s=0;s<cpu.sites;s++){obj.position.copy(wp(s));obj.updateMatrix();mesh.setMatrixAt(s,obj.matrix);mesh.setColorAt(s,shade(s));}
  mesh.instanceColor.setUsage(THREE.DynamicDrawUsage);scene.add(mesh);
  marker=new THREE.Mesh(new THREE.SphereGeometry(.68,16,12),new THREE.MeshBasicMaterial({color:'#FF5500',depthTest:false}));marker.renderOrder=5;scene.add(marker);
  route=new THREE.Line(new THREE.BufferGeometry(),new THREE.LineBasicMaterial({color:'#FF5500',transparent:true,opacity:.72,depthTest:false}));route.renderOrder=4;route.visible=false;scene.add(route);
  let down=null;canvas.addEventListener('pointerdown',e=>down=[e.clientX,e.clientY]);canvas.addEventListener('pointerup',e=>{if(!down||Math.hypot(e.clientX-down[0],e.clientY-down[1])>5)return;const r=canvas.getBoundingClientRect(),ray=new THREE.Raycaster();ray.setFromCamera({x:(e.clientX-r.left)/r.width*2-1,y:1-(e.clientY-r.top)/r.height*2},camera);const hit=ray.intersectObject(mesh)[0];if(hit){playing=false;selected=hit.instanceId;microIndex=0;refresh();}});
  canvas.addEventListener('dblclick',()=>{$('room').scrollIntoView({behavior:'smooth',block:'nearest'});});
 }catch(e){console.warn('3-D unavailable, exact 2-D fallback',e);$('three').disabled=true;$('three').title='WebGL unavailable on this device';setMode(true);}
}
function setMode(top){topMode=top;canvas.hidden=top;topCanvas.hidden=!top;$('three').setAttribute('aria-pressed',String(!top));$('top').setAttribute('aria-pressed',String(top));if(top)drawTop();}
function resize(){const w=$('viewport').clientWidth,h=$('viewport').clientHeight;if(renderer){renderer.setSize(w,h,false);camera.aspect=w/h;camera.updateProjectionMatrix();}topCanvas.width=w*devicePixelRatio;topCanvas.height=h*devicePixelRatio;if(topMode)drawTop();}
const topcols=5,gap=4,tw=64,td=32,th=Math.ceil(layout.height/topcols);
function tp(s){const y=layout.cells[3*s+1];return [y%topcols*(tw+gap)+layout.cells[3*s],Math.floor(y/topcols)*(td+gap)+layout.cells[3*s+2]];}
function topTransform(){const w=topCanvas.width,h=topCanvas.height,scale=Math.min(w/(topcols*(tw+gap)+12),h/(th*(td+gap)+20));return {scale,x:(w-scale*(topcols*(tw+gap)-gap))/2,y:(h-scale*(th*(td+gap)-gap))/2};}
function drawTop(){const {scale,x,y}=topTransform();ctx.fillStyle=slate?'#14171A':'#e8e9e5';ctx.fillRect(0,0,topCanvas.width,topCanvas.height);
 for(let s=0;s<cpu.sites;s++){const [a,b]=tp(s);ctx.fillStyle='#'+shade(s).getHexString();ctx.fillRect(x+a*scale,y+b*scale,Math.max(.7,scale*.88),Math.max(.7,scale*.88));}
 const s=activeSite(),[a,b]=tp(s);ctx.fillStyle='#FF5500';ctx.beginPath();ctx.arc(x+(a+.5)*scale,y+(b+.5)*scale,Math.max(3*devicePixelRatio,scale),0,Math.PI*2);ctx.fill();
 if(selected!==null){const [a,b]=tp(selected);ctx.strokeStyle='#1E293B';ctx.lineWidth=2*devicePixelRatio;ctx.strokeRect(x+a*scale-2,y+b*scale-2,scale+4,scale+4);}
}
topCanvas.addEventListener('click',e=>{const r=topCanvas.getBoundingClientRect(),{scale,x,y}=topTransform(),a=Math.floor(((e.clientX-r.left)*devicePixelRatio-x)/scale),b=Math.floor(((e.clientY-r.top)*devicePixelRatio-y)/scale);if(a<0||b<0)return;const layer=Math.floor(b/(td+gap))*topcols+Math.floor(a/(tw+gap)),site=layout.cellToSite(a%(tw+gap),layer,b%(td+gap));if(site>=0&&Math.floor(a/(tw+gap))<topcols){playing=false;selected=site;microIndex=0;refresh();}});
function activeSite(){return m.cursor>=0?m.cursor>>1:m.last?.site??0;}
let lastRoute=null;
function update3d(){if(!renderer||topMode)return;
 for(const s of dirty)mesh.setColorAt(s,shade(s));if(dirty.size){mesh.instanceColor.needsUpdate=true;dirty.clear();}
 marker.position.copy(wp(activeSite()));if(lastRoute===m.last)return;lastRoute=m.last;if(m.last&&m.last.next>=0){const a=wp(m.last.site),b=wp(m.last.next>>1);route.geometry.dispose();route.geometry=new THREE.BufferGeometry().setFromPoints([a,new THREE.Vector3(b.x,a.y,a.z),new THREE.Vector3(b.x,a.y,b.z),b]);route.visible=true;}else route.visible=false;
}
const programRows=[];m.program.forEach(({op,arg},i)=>{const line=document.createElement('div');line.innerHTML='<span class="num">'+String(i).padStart(2,'0')+'</span><span>'+OPCODES[op]+([1,6,7,8,9,10,11].includes(op)?' '+arg:'')+'</span>';programRows.push(line);$('program').append(line);});
$('legend').innerHTML=[['#2563EB','Bit 1'],['#E2E8F0','Bit 0'],['#FF5500','Control / actual traffic'],['#00C8FF','Resident helper'],['#F2B705','Barrel']].map(([c,l])=>'<span><i style="background:'+c+'"></i>'+l+'</span>').join('');
const roomNodes=[['barrel','B','Barrel'],['sorter','X','Material sorter'],['control-phase','C','Control phase'],['helper-phase','H','Helper phase'],['mouth','D','Data lever'],['arm0','S₀','Arm sorter'],['arm1','S₁','Arm sorter'],['out0','0','Exit 0'],['out1','1','Exit 1'],['out2','L','Exit L']];
function showRoom(){
 const s=selected??m.last?.site??activeSite(),events=m.roomEvents.filter(e=>e.site===s);
 const ev=events.length?events[Math.min(microIndex,events.length-1)]:null;
 const r=ev?.room??(s===activeSite()&&m.cursor>=0?roomStart(m.cursor&1,m.native.bits[s],m.native.stages[s]):parked(m.native.bits[s],m.native.stages[s]));
 $('partname').textContent='#'+s+' · '+cpu.names[s]+' / '+regions[layout.kind[s]];$('selected').textContent=selected===null?'LIVE':'PINNED';
 const key=(pos,who)=>pos==='phase'?who+'-phase':pos;
 const c=ev||s===activeSite()&&m.cursor>=0?key(r.control,'control'):null,h=key(r.helper,'helper');
 $('room').replaceChildren(...roomNodes.map(([id,l,name])=>{const d=document.createElement('div');d.className='node '+(id===c?'c ':'')+(id===h?'h ':'')+(id==='barrel'?'barrel ':'')+(id==='mouth'?'state'+r.bit+' ':'');d.innerHTML='<strong>'+l+'</strong>'+name;return d;}));
 $('roominfo').textContent=ev?'Recorded contact '+(Math.min(microIndex,events.length-1)+1)+' / '+events.length+' · '+ev.part+' · data bit '+r.bit+' · '+ev.who:'Boundary state · data bit '+r.bit+' · helper debt '+m.native.stages[s]+'. Ports are shown separately from seven physical sites.';
 $('contact').disabled=!events.length;
}
function refresh(){
 const o=m.read(),pc=o.pc??m.startPC;
 $('status').textContent=o.halt?'HALT · F(11) = '+o.B:o.fault?'Capacity fault':playing?'Running':'Paused';
 $('pc').textContent=o.halt?'HALT':o.fault?'FAULT':'PC '+String(pc).padStart(2,'0');$('site').textContent=fmt(activeSite());$('boundary').textContent=o.boundary?'Completed instruction boundary':'In transit · registers are provisional';
 $('registers').innerHTML=['A','B','C','D'].map(k=>'<div><small>'+k+'</small><strong>'+o[k]+'</strong></div>').join('');
 $('ram').innerHTML=o.mem.map((n,i)=>'<div class="'+(n?'marked':'')+'"><small>'+i.toString(16).toUpperCase()+'</small><strong>'+n+'</strong></div>').join('');
 programRows.forEach((r,i)=>r.classList.toggle('current',!o.halt&&!o.fault&&i===pc));
 $('play').textContent=playing?'Ⅱ Pause':'▶ Play';$('play').disabled=m.cursor<0;$('step').disabled=m.cursor<0;$('next').disabled=m.cursor<0;
 $('hops').textContent=fmt(m.hops);$('instructions').textContent=fmt(m.instructions);$('contacts').textContent=fmt(m.native.contacts);$('debt').textContent=fmt(m.native.debt);$('zoom').disabled=!m.lastCompleted;showRoom();update3d();if(topMode)drawTop();
}
function advance(n){for(let i=0;i<n&&m.cursor>=0;i++){const e=m.step();dirty.add(e.site);microIndex=0;}if(m.cursor<0)playing=false;}
$('play').onclick=()=>{playing=!playing;carry=0;refresh();};$('step').onclick=()=>{playing=false;advance(1);refresh();};$('next').onclick=()=>{playing=false;do{advance(1);}while(m.cursor>=0&&!m.boundary);refresh();};
$('reset').onclick=()=>{playing=false;m.reset();selected=null;microIndex=0;for(let i=0;i<cpu.sites;i++)dirty.add(i);$('zoomresult').textContent='Compare retained bits under another schedule.';refresh();};
$('speed').oninput=()=>{$('rate').textContent=fmt(rates[+$('speed').value])+' /s';carry=0;};
$('follow').onclick=()=>{selected=null;microIndex=0;refresh();};$('contact').onclick=()=>{playing=false;const s=selected??m.last?.site??activeSite(),n=m.roomEvents.filter(e=>e.site===s).length;if(n)microIndex=(microIndex+1)%n;refresh();};
$('zoom').onclick=()=>{playing=false;try{const z=m.zoom();$('zoomresult').textContent=z?'✓ PC '+z.pc+' · '+fmt(z.crossings)+' crossings · '+fmt(z.contacts)+' contacts · debt '+z.startDebt+' → '+z.endDebt+' · all '+fmt(cpu.sites)+' bits agree.':'No completed instruction yet.';}catch(e){$('zoomresult').textContent='FAILED: '+e.message;}refresh();};
$('three').onclick=()=>{if(renderer){setMode(false);refresh();}};$('top').onclick=()=>setMode(true);$('theme').onclick=()=>{slate=!slate;document.body.classList.toggle('slate',slate);renderer?.setClearColor(slate?'#14171A':'#e8e9e5');$('theme').textContent=slate?'☾':'☀';refresh();};
build3d();new ResizeObserver(resize).observe($('viewport'));resize();refresh();
function tick(now){const dt=Math.min(.1,(now-lastTime)/1000);lastTime=now;if(playing){carry+=rates[+$('speed').value]*dt;const n=Math.min(1500,Math.floor(carry));if(n){carry-=n;advance(n);refresh();}}if(renderer&&!topMode){orbit.update();renderer.render(scene,camera);}requestAnimationFrame(tick);}
requestAnimationFrame(tick);
