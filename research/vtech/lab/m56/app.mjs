import * as THREE from 'three';
import {SoftwareRenderer} from '../software-renderer.mjs';
import {OrbitControls} from 'three/addons/controls/OrbitControls.js';
import {initPhysics,createLab,DT} from './physics.mjs';
import {PITCH,RADIUS,colors} from './catalog.mjs';
import centerCfg from './basin-protocol.json';
async function start(){
const p=centerCfg.center,$=id=>document.getElementById(id);
await initPhysics();
const scene=new THREE.Scene();scene.background=new THREE.Color('#f4f3ef');
const camera=new THREE.PerspectiveCamera(36,1,.1,100);
let renderer;try{renderer=new THREE.WebGLRenderer({antialias:true,preserveDrawingBuffer:true})}catch{renderer=new SoftwareRenderer();}renderer.setPixelRatio(Math.min(devicePixelRatio,1.5));$('view').appendChild(renderer.domElement);
renderer.outputColorSpace=THREE.SRGBColorSpace;
const controls=new OrbitControls(camera,renderer.domElement);controls.target.set(.62,1.6,-.45);camera.position.set(5.1,4.6,9.4);controls.enableDamping=true;controls.minDistance=3;controls.maxDistance=20;controls.update();
scene.add(new THREE.HemisphereLight(0xffffff,0x778899,2.4));const light=new THREE.DirectionalLight(0xffffff,3);light.position.set(-3,7,5);scene.add(light);
const group=new THREE.Group();scene.add(group);const geomGroup=new THREE.Group(), marbleGroup=new THREE.Group();group.add(geomGroup,marbleGroup);
let lab,queue=[],slots=[],paused=false,clock=0,manual=false;
function createMesh(s){let size=s.size||[.84,s.height||.84,.84];let o=new THREE.Mesh(new THREE.BoxGeometry(...size),new THREE.MeshStandardMaterial({color:renderer.isSoftware&&!s.physical?new THREE.Color(colors[s.color]||'#d2d7d9').lerp(new THREE.Color('#f4f3ef'),.72):colors[s.color]||'#d2d7d9',roughness:.4,transparent:!s.physical,opacity:s.physical?1:.28,depthWrite:!!s.physical}));o.position.set(...s.p);if(s.rotation){let q=new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(0,1,0),s.rotation[0]);q.multiply(new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(0,0,1),s.rotation[1]));o.quaternion.copy(q)}else o.rotation.z=s.rot||0;geomGroup.add(o);}
function reset(){if(lab)lab.free();geomGroup.clear();marbleGroup.clear();slots=[];queue=[];lab=createLab('m56',{sourceHandoff:'b01',...p});lab.field=+$('field').value;lab.sigma=p.sigma;for(const s of lab.shapes)if(s.id!=='test-bench floor')createMesh(s);$('log').textContent='';$('pass').textContent='0 / 0';clock=0;paused=false;$('pause').textContent='Pausar';}
function schedule(material,at=lab.time,offset=0){queue.push({material,at,offset});queue.sort((a,b)=>a.at-b.at)}
function log(s){$('log').textContent=s+'\n'+$('log').textContent}
function step(){while(queue.length&&queue[0].at<=lab.time+DT/2){const s=queue.shift();if(!lab.drop(s.material,p.speed,s.offset)){log('Entrada ocupada: '+s.material);continue}const b=lab.balls.at(-1),g=+$('gap').value;const q=lab.strip.p(.04,-RADIUS-.012-g,s.offset);b.body.setTranslation({x:q[0]*PITCH,y:q[1]*PITCH,z:q[2]*PITCH},true);
const mat=new THREE.MeshStandardMaterial({color:s.material==='metal'?0x00bcd4:0xff5500,metalness:s.material==='metal'?.45:0,roughness:.19});const mesh=new THREE.Mesh(new THREE.SphereGeometry(RADIUS,32,24),mat);marbleGroup.add(mesh);slots.push({b,mesh,prev:q,events:[],expected:s.material==='metal'&&lab.field>0?'far':'near'});log((s.material==='metal'?'Metálica':'Comum')+' entrou no modelo');}
lab.step();const bed=lab.strip.p(lab.strip.span,0)[1]-p.receiverClearance;
for(const slot of slots){const {b,prev:a,mesh}=slot,q=Object.values(b.body.translation()).map(v=>v/PITCH);let port=null;
if(a[0]>-1.45&&q[0]<=-1.45){const f=(a[0]+1.45)/(a[0]-q[0]),y=a[1]+f*(q[1]-a[1]),z=a[2]+f*(q[2]-a[2]);if(y>1.005&&y<1.36&&Math.abs(z+1.78)<.25)port='near';}
if(a[0]<3.35&&q[0]>=3.35){const f=(3.35-a[0])/(q[0]-a[0]),y=a[1]+f*(q[1]-a[1]),z=a[2]+f*(q[2]-a[2]);if(Math.abs(y-(bed-p.receiverDrop+RADIUS))<=.10&&Math.abs(z)<=p.receiverWidth/2-RADIUS+.02&&b.body.linvel().x>0)port='far';}
if(port){slot.events.push(port);log((b.material==='metal'?'Metálica':'Comum')+' → '+(port==='far'?'saída magnética':'saída inferior')+' · '+(port===slot.expected?'correta':'incorreta'));}
slot.prev=q;mesh.position.set(...q);mesh.visible=q[1]>-.5&&Math.abs(q[0])<5&&Math.abs(q[2])<4;}
$('pass').textContent=slots.filter(s=>s.events.length===1&&s.events[0]===s.expected).length+' / '+slots.length;$('time').textContent=lab.time.toFixed(2)+' s'}
function resize(){const el=$('view');renderer.setSize(el.clientWidth,el.clientHeight);camera.aspect=el.clientWidth/el.clientHeight;camera.updateProjectionMatrix()}new ResizeObserver(resize).observe($('view'));
let prevTime=performance.now(),acc=0;function frame(t){requestAnimationFrame(frame);if(!manual&&!paused){acc+=Math.min(.05,(t-prevTime)/1000)*.5;while(acc>=DT){step();acc-=DT;}}prevTime=t;controls.update();renderer.render(scene,camera)}
$('ordinary').onclick=()=>schedule('ordinary');$('metal').onclick=()=>schedule('metal');$('pair').onclick=()=>{schedule('ordinary',lab.time,-.03);schedule('metal',lab.time+.50,.03)};$('reset').onclick=reset;$('pause').onclick=()=>{paused=!paused;$('pause').textContent=paused?'Continuar':'Pausar'};$('field').onchange=reset;$('gap').onchange=reset;
reset();resize();if(renderer.isSoftware)document.querySelector('small').textContent='UMC / LABORATÓRIO FÍSICO · VISUALIZAÇÃO CPU';window.demo={reset,advance(n){manual=true;for(let i=0;i<n;i++)step();renderer.render(scene,camera)},pair(){schedule('ordinary',0,-.03);schedule('metal',.5,.03)},get outcomes(){return slots.map(s=>({kind:s.b.material,visits:s.events,expected:s.expected}))}};requestAnimationFrame(frame);

}
start().catch(e=>{console.error(e);document.getElementById('log').textContent='Não foi possível iniciar o WebGL. Abra o replay verificado abaixo.';document.querySelector('details').open=true;});
