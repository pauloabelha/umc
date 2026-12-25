import * as THREE from 'three';
import {OrbitControls} from 'three/addons/controls/OrbitControls.js';
import {mergeGeometries} from 'three/addons/utils/BufferGeometryUtils.js';
import {roleParts,roleIndex,partColor,partSource,partBoxes,nativeId} from './crystal-parts.mjs';
import {RoomAssembly3D,drawLiftReference} from './crystal-room-3d.mjs';
import {RoomAssemblyView} from './crystal-room-view.mjs';
import {RoutedView} from './crystal-routed.mjs';
import {stockAssemblyGate} from './vtech-geom-gate.mjs';
import {ContactPlayer} from './crystal-contact-player.mjs';
import {CrystalMachine,regions} from './crystal-engine.mjs';
import {OPCODES} from './marbly8.mjs';
import {parked,roomStart} from './one-barrel-net.mjs';
import reg from './register-cell.json';
import source from './programs/fibonacci.marbly?raw';

const $=id=>document.getElementById(id),fmt=n=>n.toLocaleString('en-US'),m=new CrystalMachine(reg,source);
const player=new ContactPlayer(m);const routed=new RoutedView(m.cpu,$('routedview'),$('route-info'));let contactMode=false,routedMode=false,roomMode=false,roomSprites=true,stockGate=null;const assemblyView=new RoomAssemblyView($('roomview'),$('room-view-info'));let room3d=null,followMarble=false;
const {cpu,layout}=m,zero=new THREE.Color('#E2E8F0'),one=new THREE.Color('#2563EB'),hot=new THREE.Color('#FF5500');
const wp=s=>new THREE.Vector3(layout.cells[3*s]-31.5,layout.cells[3*s+1]*2.0-18,layout.cells[3*s+2]-15.5);
const topCanvas=$('topview'),canvas=$('crystal'),ctx=topCanvas.getContext('2d');
let renderer,scene,camera,orbit,mesh,marker,helperMarker,route,light,partsMode=false,pieces=[],detailGroup,detailMeshes=[],focusedRoom=null,selectedRole=null,topMode=false,slate=false,selected=null,microIndex=0,playing=false,carry=0,lastTime=performance.now(),dirty=new Set(),dirtyTop=new Set();
// Lazily instantiate exactly one display mesh per native role and room.
const partOffset=r=>new THREE.Vector3((r.x-1)*.30,0,(r.z-1)*.30);
function partPosition(s,r){return wp(s).add(partOffset(r));}
function staticGeometry(kind){
 const boxes=partBoxes[kind].map(([x,y,z,w,h,d,roll=0])=>{const g=new THREE.BoxGeometry(w,h,d);g.rotateZ(roll);g.translate(x,y,z);g.scale(.29,.29,.29);return g;});
 const g=mergeGeometries(boxes);boxes.forEach(b=>b.dispose());return g;
}
const nativeColor=new THREE.Color();
function pieceShade(s,r){let bit=0;if(r.kind==='lever'){const state=player.pending?.rooms.get(s);if(r.id==='mouth')bit=state?.bit??m.native.bits[s];if(r.id==='helper-phase')bit=state?.hPhase??(m.native.stages[s]!==0?1:0);if(r.id==='control-phase')bit=state?.cPhase??0;}return nativeColor.set(partColor(r,bit));}
// At crystal scale all 262,976 sites have a static role silhouette. Only
// the focused room gets detailed 3-D profiles; this avoids millions of
// invisible triangles while preserving the exact part IDs and colors.
function overviewGeometry(kind){
 const shape=new THREE.Shape(),points=kind==='barrel'?[[-.12,-.08],[-.10,-.12],[.10,-.12],[.13,0],[.10,.12],[-.10,.12],[-.12,.08]]:kind==='sorter'?[[-.135,-.07],[.135,-.07],[.135,.07],[-.135,.07]]:[[-.135,-.045],[-.045,-.075],[.045,-.075],[.135,-.045],[.135,.045],[.045,.075],[-.045,.075],[-.135,.045]];
 points.forEach(([x,y],i)=>i?shape.lineTo(x,y):shape.moveTo(x,y));shape.closePath();const g=new THREE.ShapeGeometry(shape);g.rotateX(-Math.PI/2);g.translate(0,-.12,0);return g;
}
function buildPieces(){
 if(pieces.length||!renderer)return;
 const geoms=Object.fromEntries(['barrel','sorter','lever'].map(k=>[k,overviewGeometry(k)]));const details=Object.fromEntries(['barrel','sorter','lever'].map(k=>[k,staticGeometry(k)]));detailGroup=new THREE.Group();detailGroup.visible=false;scene.add(detailGroup);
 for(const [role,r] of roleParts.entries()){
  const part=new THREE.InstancedMesh(geoms[r.kind],new THREE.MeshBasicMaterial({side:THREE.DoubleSide}),cpu.sites);
  part.userData.role=role;
  for(let s=0;s<cpu.sites;s++){obj.position.copy(partPosition(s,r));obj.updateMatrix();part.setMatrixAt(s,obj.matrix);part.setColorAt(s,pieceShade(s,r));}
  part.instanceColor.setUsage(THREE.DynamicDrawUsage);part.visible=false;scene.add(part);pieces.push(part);const detailed=new THREE.Mesh(details[r.kind],new THREE.MeshStandardMaterial({roughness:.5,metalness:.02}));detailed.position.copy(partOffset(r));detailed.userData.role=role;detailGroup.add(detailed);detailMeshes.push(detailed);
 }
}
function setRepresentation(parts){$('follow-marble').disabled=false;
 roomMode=false;if(room3d)room3d.enabled=false;$('connected-room').setAttribute('aria-pressed','false');$('roomview').hidden=true;$('room-tools').hidden=true;routedMode=false;$('three').disabled=!renderer;$('focus-room').disabled=!renderer;$('overview').disabled=!renderer;$('routed').setAttribute('aria-pressed','false');$('route-tools').hidden=true;$('routedview').hidden=true;$('viewport').classList.remove('route-active');canvas.hidden=topMode;topCanvas.hidden=!topMode;partsMode=parts;selectedRole=null;lastRoute=null;if(!renderer&&!topMode)build3d();
 $('switches').setAttribute('aria-pressed',String(!parts));$('parts').setAttribute('aria-pressed',String(parts));
 $('partcount').textContent=parts?fmt(cpu.sites*7)+' native model parts':fmt(cpu.sites)+' switches';
 $('representation-note').textContent=parts?'Static M-18/M-56 silhouettes at overview; Focus reveals the detailed miniature. Levers are unqualified model pieces. Each part is a real VTech-Net site, not a fitted stock assembly. L0 open.':'Logical cubes represent switch IDs. Tangelo Manhattan connectors identify actual wire transitions, not gravity tracks. L0 physical geometry remains open.';
 if(renderer){if(parts)buildPieces();mesh.visible=!parts;for(const p of pieces)p.visible=parts;if(!parts&&detailGroup)detailGroup.visible=false;for(let s=0;s<cpu.sites;s++)dirty.add(s);}
 refresh();
}
const rates=[1,10,100,1000,10000],obj=new THREE.Object3D(),color=new THREE.Color();
function shade(s){color.copy(player.shownBits[s]?one:zero);if(m.hits[s])color.lerp(hot,Math.min(.65,.12*Math.log2(1+m.hits[s])));return color;}
function makeHalo(rgb,size){
 const c=document.createElement('canvas');c.width=c.height=64;const ctx=c.getContext('2d'),g=ctx.createRadialGradient(32,32,2,32,32,32);g.addColorStop(0,'rgba('+rgb+',.50)');g.addColorStop(.35,'rgba('+rgb+',.23)');g.addColorStop(1,'rgba('+rgb+',0)');ctx.fillStyle=g;ctx.fillRect(0,0,64,64);const sprite=new THREE.Sprite(new THREE.SpriteMaterial({map:new THREE.CanvasTexture(c),transparent:true,depthTest:false,depthWrite:false}));sprite.scale.set(size,size,1);sprite.renderOrder=4;return sprite;
}
function build3d(){
 try{
  renderer=new THREE.WebGLRenderer({canvas,antialias:true,alpha:false,powerPreference:'high-performance'});
  renderer.setPixelRatio(Math.min(devicePixelRatio,1.75));renderer.setClearColor('#e8e9e5');
  scene=new THREE.Scene();camera=new THREE.PerspectiveCamera(42,1,.1,800);camera.position.set(95,75,105);
  orbit=new OrbitControls(camera,canvas);orbit.enableDamping=true;orbit.dampingFactor=.1;orbit.target.set(0,0,0);orbit.minDistance=2.8;orbit.maxDistance=350;
  scene.add(new THREE.HemisphereLight('#ffffff','#9fa8ad',2.6));light=new THREE.DirectionalLight('#fff5df',3);light.position.set(-20,60,30);scene.add(light);
  // Instancing: one immutable matrix and live color per unique ideal switch.
  mesh=new THREE.InstancedMesh(new THREE.BoxGeometry(.83,.83,.83),new THREE.MeshStandardMaterial({roughness:.46,metalness:.02}),cpu.sites);
  for(let s=0;s<cpu.sites;s++){obj.position.copy(wp(s));obj.updateMatrix();mesh.setMatrixAt(s,obj.matrix);mesh.setColorAt(s,shade(s));}
  mesh.instanceColor.setUsage(THREE.DynamicDrawUsage);scene.add(mesh);
  marker=new THREE.Mesh(new THREE.SphereGeometry(.68,16,12),new THREE.MeshBasicMaterial({color:'#FF5500',depthTest:false}));marker.renderOrder=5;marker.add(makeHalo('255,85,0',4));scene.add(marker);helperMarker=new THREE.Mesh(new THREE.SphereGeometry(.105,10,8),new THREE.MeshBasicMaterial({color:'#00C8FF',depthTest:false}));helperMarker.renderOrder=6;helperMarker.add(makeHalo('0,200,255',.7));helperMarker.visible=false;scene.add(helperMarker);
  route=new THREE.Line(new THREE.BufferGeometry(),new THREE.LineBasicMaterial({color:'#FF5500',transparent:true,opacity:.72,depthTest:false}));route.renderOrder=4;route.visible=false;scene.add(route);
  let down=null;canvas.addEventListener('pointerdown',e=>down=[e.clientX,e.clientY]);canvas.addEventListener('pointerup',e=>{if(!down||Math.hypot(e.clientX-down[0],e.clientY-down[1])>5)return;const r=canvas.getBoundingClientRect(),ray=new THREE.Raycaster();ray.setFromCamera({x:(e.clientX-r.left)/r.width*2-1,y:1-(e.clientY-r.top)/r.height*2},camera);const hit=(partsMode?ray.intersectObjects([...pieces,...(detailGroup?.visible?detailMeshes:[])],false):ray.intersectObject(mesh))[0];if(hit){setFollow(false,{refreshView:false});playing=false;selected=hit.instanceId??focusedRoom;selectedRole=partsMode?hit.object.userData.role:null;microIndex=0;refresh();}});
  canvas.addEventListener('dblclick',()=>{$('room').scrollIntoView({behavior:'smooth',block:'nearest'});});
 }catch(e){console.warn('3-D unavailable, exact 2-D fallback',e);$('three').disabled=true;$('focus-room').disabled=true;$('overview').disabled=true;$('three').title='WebGL unavailable on this device';setMode(true);}
}
function setMode(top){topMode=top;canvas.hidden=roomMode||routedMode||top;topCanvas.hidden=roomMode||routedMode||!top;$('routedview').hidden=!routedMode;$('three').setAttribute('aria-pressed',String(!top));$('top').setAttribute('aria-pressed',String(top));if(roomMode){if(room3d)room3d.enabled=true;drawRoomAssembly();}else if(routedMode)drawRoute();else if(top)drawTop();}
function resize(){const w=$('viewport').clientWidth,h=$('viewport').clientHeight;if(renderer){renderer.setSize(w,h,false);camera.aspect=w/h;camera.updateProjectionMatrix();}topCanvas.width=w*devicePixelRatio;topCanvas.height=h*devicePixelRatio;if(roomMode){if(room3d)room3d.enabled=true;drawRoomAssembly();}else if(routedMode)drawRoute();else if(topMode)drawTop();}
const topcols=5,gap=4,tw=64,td=32,th=Math.ceil(layout.height/topcols);
const atlas=document.createElement('canvas');atlas.width=(topcols*(tw+gap)-gap)*3;atlas.height=(th*(td+gap)-gap)*3;
const atlasCtx=atlas.getContext('2d'),atlasImage=atlasCtx.createImageData(atlas.width,atlas.height);
let atlasKey='';
function pixel(x,y,hex){const p=4*(y*atlas.width+x);atlasImage.data[p]=hex>>16;atlasImage.data[p+1]=(hex>>8)&255;atlasImage.data[p+2]=hex&255;atlasImage.data[p+3]=255;}
function writeAtlasSite(s){const [x,y]=tp(s).map(i=>i*3);
 if(partsMode){for(const r of roleParts)pixel(x+r.x,y+r.z,pieceShade(s,r).getHex());}
 else{const hex=shade(s).getHex();for(let j=0;j<3;j++)for(let i=0;i<3;i++)pixel(x+i,y+j,hex);}
}
function updateAtlas(){
 const key=String(partsMode)+':'+String(slate);
 const changed=key!==atlasKey||dirtyTop.size>0;if(key!==atlasKey){atlasImage.data.fill(0);for(let s=0;s<cpu.sites;s++)writeAtlasSite(s);atlasKey=key;}
 else for(const s of dirtyTop)writeAtlasSite(s);
 if(changed)atlasCtx.putImageData(atlasImage,0,0);
 dirtyTop.clear();
}

function tp(s){const y=layout.cells[3*s+1];return [y%topcols*(tw+gap)+layout.cells[3*s],Math.floor(y/topcols)*(td+gap)+layout.cells[3*s+2]];}
function topTransform(){const w=topCanvas.width,h=topCanvas.height,scale=Math.min(w/(topcols*(tw+gap)+12),h/(th*(td+gap)+20));if(followMarble){const [a,b]=tp(activeSite()),z=scale*8;return {scale:z,x:w/2-(a+.5)*z,y:h/2-(b+.5)*z};}return {scale,x:(w-scale*(topcols*(tw+gap)-gap))/2,y:(h-scale*(th*(td+gap)-gap))/2};}
function drawTop(){const {scale,x,y}=topTransform();ctx.fillStyle=slate?'#14171A':'#e8e9e5';ctx.fillRect(0,0,topCanvas.width,topCanvas.height);
 updateAtlas();ctx.imageSmoothingEnabled=false;ctx.drawImage(atlas,x,y,atlas.width*scale/3,atlas.height*scale/3);
 const s=activeSite(),[a,b]=tp(s);const hx=x+(a+.5)*scale,hy=y+(b+.5)*scale,g=ctx.createRadialGradient(hx,hy,1,hx,hy,Math.max(9*devicePixelRatio,scale*2));g.addColorStop(0,'rgba(255,85,0,.55)');g.addColorStop(1,'rgba(255,85,0,0)');ctx.fillStyle=g;ctx.fillRect(hx-20*devicePixelRatio,hy-20*devicePixelRatio,40*devicePixelRatio,40*devicePixelRatio);ctx.fillStyle='#FF5500';ctx.beginPath();ctx.arc(hx,hy,Math.max(3*devicePixelRatio,scale),0,Math.PI*2);ctx.fill();
 if(partsMode&&player.contact){const event=player.contact,[a,b]=tp(event.site),r=roleParts[roleIndex(event.who==='helper'?event.room.helper:event.room.control,event.who==='helper'?'helper':'control')];ctx.fillStyle=event.who==='helper'||event.idle?'#00C8FF':'#FF5500';ctx.beginPath();ctx.arc(x+(a+(r?r.x/3+.16:.5))*scale,y+(b+(r?r.z/3+.16:.5))*scale,Math.max(2*devicePixelRatio,scale*.25),0,Math.PI*2);ctx.fill();}
 if(selected!==null){const [a,b]=tp(selected);ctx.strokeStyle='#1E293B';ctx.lineWidth=2*devicePixelRatio;const r=partsMode&&selectedRole!==null?roleParts[selectedRole]:null;ctx.strokeRect(x+(a+(r?r.x/3:0))*scale-2,y+(b+(r?r.z/3:0))*scale-2,scale/(r?3:1)+4,scale/(r?3:1)+4);}
}
topCanvas.addEventListener('click',e=>{const r=topCanvas.getBoundingClientRect(),{scale,x,y}=topTransform(),a=Math.floor(((e.clientX-r.left)*devicePixelRatio-x)/scale),b=Math.floor(((e.clientY-r.top)*devicePixelRatio-y)/scale);if(a<0||b<0)return;const layer=Math.floor(b/(td+gap))*topcols+Math.floor(a/(tw+gap)),site=layout.cellToSite(a%(tw+gap),layer,b%(td+gap));if(site>=0&&Math.floor(a/(tw+gap))<topcols){setFollow(false,{refreshView:false});playing=false;selected=site;const ax=((e.clientX-r.left)*devicePixelRatio-x)/scale,by=((e.clientY-r.top)*devicePixelRatio-y)/scale;const ri=roleParts.findIndex(p=>p.x===Math.floor((ax-a)*3)&&p.z===Math.floor((by-b)*3));selectedRole=partsMode&&ri>=0?ri:null;microIndex=0;refresh();}});
function activeSite(){return player.controlRoom();}
function setFollow(on,{refreshView=true}={}){
 followMarble=on;const button=$('follow-marble');button.setAttribute('aria-pressed',String(on));button.textContent=on?'● Following marble':'◎ Follow marble';
 if(on){selected=null;selectedRole=null;microIndex=0;if(renderer&&!roomMode&&!routedMode){const target=wp(activeSite()),direction=camera.position.clone().sub(orbit.target).normalize();orbit.target.copy(target);camera.position.copy(target).addScaledVector(direction,12);}}
 if(room3d)room3d.setFollow(on&&roomMode);
 if(refreshView)refresh();
}
let lastRoute=null;
function update3d(){if(!renderer||topMode||routedMode||roomMode)return;
 for(const s of dirty){mesh.setColorAt(s,shade(s));if(pieces.length)for(const [i,r] of roleParts.entries())pieces[i].setColorAt(s,pieceShade(s,r));}if(dirty.size){mesh.instanceColor.needsUpdate=true;for(const p of pieces)p.instanceColor.needsUpdate=true;dirty.clear();}
 if(partsMode&&detailGroup){detailGroup.visible=focusedRoom!==null;if(detailGroup.visible){detailGroup.position.copy(wp(focusedRoom));for(const [i,r] of roleParts.entries())detailMeshes[i].material.color.copy(pieceShade(focusedRoom,r));}}
 const aRoom=activeSite(),ctrlState=player.room(aRoom),cursorRole=player.shownCursor>=0?roleIndex(ctrlState.control,'control'):-1;
 marker.position.copy(partsMode&&cursorRole>=0?partPosition(activeSite(),roleParts[cursorRole]):wp(activeSite()));marker.scale.setScalar(partsMode?.28:1);if(followMarble){const delta=marker.position.clone().sub(orbit.target);orbit.target.add(delta);camera.position.add(delta);}const active=player.contact?.site??activeSite(),helperRole=roleIndex(player.room(active).helper,'helper');helperMarker.visible=partsMode&&helperRole>=0;if(helperMarker.visible){helperMarker.position.copy(partPosition(active,roleParts[helperRole]));helperMarker.position.y+=.16;helperMarker.position.z+=.07;}if(player.inFlight){route.visible=false;lastRoute=null;return;}if(lastRoute===m.last)return;lastRoute=m.last;if(m.last&&m.last.next>=0){const a=wp(m.last.site),b=wp(m.last.next>>1);route.geometry.dispose();route.geometry=new THREE.BufferGeometry().setFromPoints([a,new THREE.Vector3(b.x,a.y,a.z),new THREE.Vector3(b.x,a.y,b.z),b]);route.visible=true;}else route.visible=false;
}
const programRows=[];m.program.forEach(({op,arg},i)=>{const line=document.createElement('div');line.innerHTML='<span class="num">'+String(i).padStart(2,'0')+'</span><span>'+OPCODES[op]+([1,6,7,8,9,10,11].includes(op)?' '+arg:'')+'</span>';programRows.push(line);$('program').append(line);});
$('legend').innerHTML=[['#2563EB','Bit 1'],['#E2E8F0','Bit 0'],['#FF5500','Control / actual traffic'],['#00C8FF','Resident helper'],['#F2B705','Barrel']].map(([c,l])=>'<span><i style="background:'+c+'"></i>'+l+'</span>').join('');
const roomNodes=[['barrel','B','Barrel'],['sorter','X','Material sorter'],['control-phase','C','Control phase'],['helper-phase','H','Helper phase'],['mouth','D','Data lever'],['arm0','S₀','Arm sorter'],['arm1','S₁','Arm sorter'],['out0','0','Exit 0'],['out1','1','Exit 1'],['out2','L','Exit L']];
function showRoom(){
 const s=selected??player.contact?.site??m.last?.site??activeSite(),events=m.roomEvents.filter(e=>e.site===s);
 const ev=player.inFlight?(player.contact?.site===s?player.contact:null):(events.length?events[Math.min(microIndex,events.length-1)]:null);
 const r=ev?.room??player.room(s);
 $('partname').textContent='#'+s+' · '+cpu.names[s]+' / '+regions[layout.kind[s]]+(selectedRole!==null?' · leaf '+nativeId(s,selectedRole)+' · '+roleParts[selectedRole].label:'');$('selected').textContent=selected===null?'LIVE':'PINNED';if(selected!==null&&document.activeElement!==$('inspect-id'))$('inspect-id').value=selected;
 const key=(pos,who)=>pos==='phase'?who+'-phase':pos;
 const c=ev&&!ev.idle||s===activeSite()&&player.shownCursor>=0?key(r.control,'control'):null,h=key(r.helper,'helper');
 $('room').replaceChildren(...roomNodes.map(([id,l,name])=>{const d=document.createElement('div');d.className='node '+(id===c?'c ':'')+(id===h?'h ':'')+(id==='barrel'?'barrel ':'')+(id==='mouth'?'state'+r.bit+' ':'');const p=roleParts.find(r=>r.id===id);if(partsMode&&p){d.classList.add('part-'+p.kind);d.onclick=()=>{playing=false;selected=s;selectedRole=roleParts.indexOf(p);refresh();};d.title=partSource(p);d.innerHTML='<strong>'+l+'</strong>'+name+'<small>'+(p.stock??'unqualified')+'</small>';}else d.innerHTML='<strong>'+l+'</strong>'+name;return d;}));
 $('roominfo').textContent=ev?(player.inFlight?'Live contact '+player.pending.index+' / '+player.pending.events.length:'Recorded contact '+(Math.min(microIndex,events.length-1)+1)+' / '+events.length)+' · '+ev.part+' · data bit '+r.bit+' · '+ev.who:'Boundary state · data bit '+r.bit+' · helper debt '+m.native.stages[s]+'. Ports are shown separately from seven physical sites.';
 $('contact').disabled=player.inFlight||!events.length;
}
function refresh(){
 const o=player.read(),pc=o.pc??player.shownPC;
 $('status').textContent=o.halt?'HALT · F(11) = '+o.B:o.fault?'Capacity fault':playing?'Running':'Paused';
 $('pc').textContent=o.halt?'HALT':o.fault?'FAULT':'PC '+String(pc).padStart(2,'0');$('site').textContent=fmt(activeSite());$('boundary').textContent=o.boundary?'Completed instruction boundary':'In transit · registers are provisional';
 $('registers').innerHTML=['A','B','C','D'].map(k=>'<div><small>'+k+'</small><strong>'+o[k]+'</strong></div>').join('');
 $('ram').innerHTML=o.mem.map((n,i)=>'<div class="'+(n?'marked':'')+'"><small>'+i.toString(16).toUpperCase()+'</small><strong>'+n+'</strong></div>').join('');
 programRows.forEach((r,i)=>r.classList.toggle('current',!o.halt&&!o.fault&&i===pc));
 $('play').textContent=playing?'Ⅱ Pause':'▶ Play';$('play').disabled=!player.inFlight&&m.cursor<0;$('step').disabled=!player.inFlight&&m.cursor<0;$('next').disabled=!player.inFlight&&m.cursor<0;$('contact-play').disabled=player.inFlight;$('step').textContent=contactMode?'One contact':'Step';
 $('hops').textContent=fmt(player.shownHops);$('instructions').textContent=fmt(player.shownInstructions);$('contacts').textContent=fmt(player.shownContacts);$('debt').textContent=fmt(player.shownDebt);$('debt-label').textContent=player.inFlight?'DEBT AT ENTRY':'HELPER DEBT';$('zoom').disabled=player.inFlight||!m.lastCompleted;showRoom();update3d();if(roomMode){if(room3d)room3d.enabled=true;drawRoomAssembly();}else if(routedMode)drawRoute();else if(topMode)drawTop();
}
function touch(s){dirty.add(s);dirtyTop.add(s);}
function advance(n){for(let i=0;i<n&&(player.inFlight||m.cursor>=0);i++){if(contactMode){
 const q=player.step();if(!q)break;touch(q.event.site);if(q.completed)for(const e of m.roomEvents)touch(e.site);
 }else{const e=m.step();touch(e.site);for(const event of m.roomEvents)touch(event.site);}microIndex=0;}if(!player.inFlight&&m.cursor<0)playing=false;}
$('play').onclick=()=>{playing=!playing;carry=0;if(playing)$('route-progress').value=1000;refresh();};$('step').onclick=()=>{playing=false;advance(1);refresh();};$('next').onclick=()=>{playing=false;do{advance(1);}while(player.inFlight||m.cursor>=0&&!m.boundary);refresh();};
$('reset').onclick=()=>{playing=false;player.reset();m.reset();selected=null;selectedRole=null;microIndex=0;for(let i=0;i<cpu.sites;i++){dirty.add(i);dirtyTop.add(i);}$('zoomresult').textContent='Compare retained bits under another schedule.';refresh();};
function showRate(){$('rate').textContent=fmt(rates[+$('speed').value])+(contactMode?' contacts/s':' hops/s');}
$('speed').oninput=()=>{showRate();carry=0;};
$('contact-play').onclick=()=>{if(player.inFlight)return;playing=false;contactMode=!contactMode;$('contact-play').setAttribute('aria-pressed',String(contactMode));if(contactMode){if(!routedMode&&!roomMode)setRepresentation(true);$('speed').value=1;}showRate();carry=0;refresh();};
$('follow-marble').onclick=()=>{if(!followMarble&&roomMode&&!contactMode&&!player.inFlight){contactMode=true;$('contact-play').setAttribute('aria-pressed','true');$('speed').value=1;showRate();carry=0;}setFollow(!followMarble);};
$('follow').onclick=()=>{selected=null;selectedRole=null;microIndex=0;refresh();};
$('inspect-go').onclick=()=>{const s=Number($('inspect-id').value);if(!Number.isInteger(s)||s<0||s>=cpu.sites)return;setFollow(false,{refreshView:false});playing=false;selected=s;selectedRole=null;microIndex=0;refresh();};
$('switches').onclick=()=>setRepresentation(false);$('parts').onclick=()=>setRepresentation(true);
function drawRoomAssembly(){
 const s=followMarble?activeSite():selected??player.contact?.site??m.last?.site??activeSite(),events=m.roomEvents.filter(e=>e.site===s);
 const e=followMarble?(player.inFlight&&player.contact?.site===s?player.contact:!player.inFlight&&player.shownCursor<0?events.filter(e=>!e.idle).at(-1)??null:null):player.inFlight?(player.contact?.site===s?player.contact:null):(events.length?events[Math.min(microIndex,events.length-1)]:null);
 const state=e?.room??player.room(s);
 if(!room3d){room3d=new RoomAssembly3D($('roomview'),$('room-view-info'));room3d.onManualFocus=()=>{setFollow(false,{refreshView:false});};}
 room3d.enabled=true;room3d.showRoutingSketch=$('routing-sketch').checked;
 if(room3d.following!==followMarble)room3d.setFollow(followMarble);
 room3d.update(s,state,e,roomSprites,topMode);
}
$('connected-room').onclick=()=>{$('follow-marble').disabled=false;playing=false;roomMode=true;routedMode=false;topMode=false;$('three').disabled=false;$('focus-room').disabled=false;$('overview').disabled=false;$('three').setAttribute('aria-pressed','true');$('top').setAttribute('aria-pressed','false');canvas.hidden=true;topCanvas.hidden=true;$('routedview').hidden=true;$('route-tools').hidden=true;$('roomview').hidden=false;$('room-tools').hidden=false;$('viewport').classList.add('route-active');for(const id of ['switches','parts','routed'])$(id).setAttribute('aria-pressed','false');$('connected-room').setAttribute('aria-pressed','true');$('partcount').textContent='7 sites · 5 mergers · 20 transports';$('representation-note').textContent='Unplaced room components. Both styles show the same modeled parts. No tracks have been fitted between them. L0 remains open.';refresh();for(const im of Object.values(assemblyView.images))im.addEventListener('load',()=>{if(roomMode)drawRoomAssembly();},{once:true});};
function refreshLiftReference(){if(!$('lift-reference').open)return;const stack=drawLiftReference($('lift-view'),+$('lift-n').value);$('lift-info').textContent=stack.n+' actual modeled wheel instances; '+(stack.rise/.06).toFixed(3)+' lattice levels net rise after passive seams. Extracted from the previously simulated four-lift counter fixture; not placed in this CPU and not stock-certified.';}
$('lift-reference').addEventListener('toggle',refreshLiftReference);$('lift-n').onchange=refreshLiftReference;
$('routing-sketch').onchange=()=>room3d?.setRoutingSketch($('routing-sketch').checked);
$('room-cubes').onclick=()=>{roomSprites=false;$('room-cubes').setAttribute('aria-pressed','true');$('room-sprites').setAttribute('aria-pressed','false');drawRoomAssembly();};
$('room-zoom-in').onclick=()=>{if(roomMode){setMode(false);room3d?.changeZoom(1.35);}};$('room-zoom-out').onclick=()=>{if(roomMode){setMode(false);room3d?.changeZoom(1/1.35);}};
$('room-sprites').onclick=()=>{roomSprites=true;$('room-cubes').setAttribute('aria-pressed','false');$('room-sprites').setAttribute('aria-pressed','true');drawRoomAssembly();};
function drawRoute(){routed.update(player.inFlight?player.pending.previous:m.last,topMode,+$('route-progress').value/1000);}
$('routed').onclick=()=>{setFollow(false,{refreshView:false});$('follow-marble').disabled=true;roomMode=false;if(room3d)room3d.enabled=false;$('connected-room').setAttribute('aria-pressed','false');$('roomview').hidden=true;$('room-tools').hidden=true;playing=false;routedMode=true;partsMode=false;$('three').disabled=false;canvas.hidden=true;topCanvas.hidden=true;$('routedview').hidden=false;$('route-tools').hidden=false;$('viewport').classList.add('route-active');if(!stockGate){stockGate=stockAssemblyGate(m.cpu);$('stock-count').textContent=fmt(stockGate.counts.poweredAscentSegments)+' powered ascent segments · stock M-09 wheel count unknown';$('stock-obligations').replaceChildren(...stockGate.obligations.map(o=>{const li=document.createElement('li');li.textContent=(o.part??'Unidentified '+o.id)+': '+o.open;return li;}));}$('focus-room').disabled=false;$('overview').disabled=false;$('switches').setAttribute('aria-pressed','false');$('parts').setAttribute('aria-pressed','false');$('routed').setAttribute('aria-pressed','true');$('partcount').textContent='L0 · conditional routed plan';$('representation-note').textContent='Actual compiler-produced route centreline including powered lifts and explicit passive merge boundaries. No stock assembly or support geometry yet certified.';refresh();};
$('route-progress').oninput=()=>{playing=false;drawRoute();};

$('focus-room').onclick=()=>{setFollow(false,{refreshView:false});if(roomMode){playing=false;setMode(false);room3d?.focus();return;}if(routedMode){setMode(false);return;}if(!renderer)return;playing=false;setMode(false);focusedRoom=selected??activeSite();const target=wp(focusedRoom),direction=camera.position.clone().sub(orbit.target).normalize();orbit.target.copy(target);camera.position.copy(target).addScaledVector(direction,4.5);orbit.update();refresh();};
$('overview').onclick=()=>{setFollow(false,{refreshView:false});if(roomMode){setMode(false);room3d?.reset();return;}if(routedMode){setMode(true);return;}if(!renderer)return;setMode(false);focusedRoom=null;orbit.target.set(0,0,0);camera.position.set(95,75,105);orbit.update();refresh();};$('contact').onclick=()=>{setFollow(false,{refreshView:false});playing=false;const s=selected??m.last?.site??activeSite(),n=m.roomEvents.filter(e=>e.site===s).length;if(n)microIndex=(microIndex+1)%n;refresh();};
$('zoom').onclick=()=>{playing=false;try{const z=m.zoom();$('zoomresult').textContent=z?'✓ PC '+z.pc+' · '+fmt(z.crossings)+' crossings · '+fmt(z.contacts)+' contacts · debt '+z.startDebt+' → '+z.endDebt+' · all '+fmt(cpu.sites)+' bits agree.':'No completed instruction yet.';}catch(e){$('zoomresult').textContent='FAILED: '+e.message;}refresh();};
$('three').onclick=()=>{if(renderer||routedMode||roomMode){setMode(false);refresh();}};$('top').onclick=()=>setMode(true);$('theme').onclick=()=>{slate=!slate;document.body.classList.toggle('slate',slate);renderer?.setClearColor(slate?'#14171A':'#e8e9e5');$('theme').textContent=slate?'☾':'☀';refresh();};
showRate();if(new URLSearchParams(location.search).get('view')!=='room')build3d();new ResizeObserver(resize).observe($('viewport'));resize();refresh();if(new URLSearchParams(location.search).get('view')==='routed'){$('routed').click();setMode(false);}else if(new URLSearchParams(location.search).get('view')==='room'){$('connected-room').click();if(new URLSearchParams(location.search).get('style')==='voxels')$('room-cubes').click();}if(new URLSearchParams(location.search).get('follow')==='1'&&!routedMode)$('follow-marble').click();
function tick(now){const dt=Math.min(.1,(now-lastTime)/1000);lastTime=now;if(playing){carry+=rates[+$('speed').value]*dt;const n=Math.min(1500,Math.floor(carry));if(n){carry-=n;advance(n);refresh();}}if(renderer&&!topMode&&!routedMode&&!roomMode){orbit.update();renderer.render(scene,camera);}requestAnimationFrame(tick);}
requestAnimationFrame(tick);
