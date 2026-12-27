import * as THREE from 'three';
import {SoftwareRenderer} from '../software-renderer.mjs';
import {OrbitControls} from 'three/addons/controls/OrbitControls.js';
import {initPhysics,createLab,DT} from './physics.mjs';
import {PITCH,RADIUS,colors} from './catalog.mjs';
import centerCfg from './basin-protocol.json';
import {observedPort,receipt} from './trial-receipt.mjs';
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
let lab,queue=[],slots=[],paused=false,refused=0,manual=false;
function createMesh(s){let size=s.size||[.84,s.height||.84,.84];let o=new THREE.Mesh(new THREE.BoxGeometry(...size),new THREE.MeshStandardMaterial({color:renderer.isSoftware&&!s.physical?new THREE.Color(colors[s.color]||'#d2d7d9').lerp(new THREE.Color('#f4f3ef'),.72):colors[s.color]||'#d2d7d9',roughness:.4,transparent:!s.physical,opacity:s.physical?1:.28,depthWrite:!!s.physical}));o.position.set(...s.p);if(s.rotation){let q=new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(0,1,0),s.rotation[0]);q.multiply(new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(0,0,1),s.rotation[1]));o.quaternion.copy(q)}else o.rotation.z=s.rot||0;geomGroup.add(o);}
function reset(){if(lab)lab.free();geomGroup.clear();marbleGroup.clear();slots=[];queue=[];refused=0;lab=createLab('m56',{sourceHandoff:'b01',...p});lab.field=+$('field').value;lab.sigma=p.sigma;for(const s of lab.shapes)if(s.id!=='test-bench floor')createMesh(s);$('log').textContent='';updateReceipt();paused=false;$('pause').textContent='Pausar';}
function schedule(material,at=lab.time,offset=0){queue.push({material,at,offset});queue.sort((a,b)=>a.at-b.at);updateReceipt()}
function updateReceipt(){const r=receipt(queue.length,refused,slots,lab.time);$('pass').textContent=r.correct+' / '+r.requested;$('receipt').textContent='Solicitadas: '+r.requested+' · Recusadas: '+r.refused+' · Admitidas: '+r.admitted+' · Na fila: '+r.queued+' · Em trânsito: '+r.pending+' · Falhas: '+r.failed;}
function log(s){$('log').textContent=s+'\n'+$('log').textContent}
function step(){while(queue.length&&queue[0].at<=lab.time+DT/2){const s=queue.shift();if(!lab.drop(s.material,p.speed,s.offset,+$('gap').value)){refused++;log('Entrada ocupada ou limite atingido: '+s.material);continue}const b=lab.balls.at(-1),q=Object.values(b.body.translation()).map(v=>v/PITCH);
const mat=new THREE.MeshStandardMaterial({color:s.material==='metal'?0x00bcd4:0xff5500,metalness:s.material==='metal'?.45:0,roughness:.19});const mesh=new THREE.Mesh(new THREE.SphereGeometry(RADIUS,32,24),mat);marbleGroup.add(mesh);slots.push({b,mesh,prev:q,events:[],start:lab.time,firstExit:null,expected:s.material==='metal'&&lab.field>0?'far':'near'});log((s.material==='metal'?'Metálica':'Comum')+' entrou no modelo');}
lab.step();const bed=lab.strip.p(lab.strip.span,0)[1]-p.receiverClearance;
for(const slot of slots){const {b,prev:a,mesh}=slot,q=Object.values(b.body.translation()).map(v=>v/PITCH);const port=observedPort(a,q,b.body.linvel().x,bed,p);
if(port){if(slot.firstExit===null)slot.firstExit=lab.time;slot.events.push(port);log((b.material==='metal'?'Metálica':'Comum')+' → '+(port==='far'?'saída magnética':'saída inferior')+' · '+(port===slot.expected?'correta':'incorreta'));}
slot.prev=q;mesh.position.set(...q);mesh.visible=q[1]>-.5&&Math.abs(q[0])<5&&Math.abs(q[2])<4;}
updateReceipt();$('time').textContent=lab.time.toFixed(2)+' s'}
function resize(){const el=$('view');renderer.setSize(el.clientWidth,el.clientHeight);camera.aspect=el.clientWidth/el.clientHeight;camera.updateProjectionMatrix()}new ResizeObserver(resize).observe($('view'));
let prevTime=performance.now(),acc=0;function frame(t){requestAnimationFrame(frame);if(!manual&&!paused){acc+=Math.min(.05,(t-prevTime)/1000)*.5;while(acc>=DT){step();acc-=DT;}}prevTime=t;controls.update();renderer.render(scene,camera)}
$('ordinary').onclick=()=>schedule('ordinary');$('metal').onclick=()=>schedule('metal');$('pair').onclick=()=>{schedule('ordinary',lab.time,-.03);schedule('metal',lab.time+.50,.03)};$('reset').onclick=reset;$('pause').onclick=()=>{paused=!paused;$('pause').textContent=paused?'Continuar':'Pausar'};$('field').onchange=reset;$('gap').onchange=reset;
reset();resize();if(renderer.isSoftware)document.querySelector('small').textContent='UMC / LABORATÓRIO FÍSICO · VISUALIZAÇÃO CPU';window.demo={reset,advance(n){manual=true;for(let i=0;i<n;i++)step();renderer.render(scene,camera)},pair(){schedule('ordinary',0,-.03);schedule('metal',.5,.03)},get receipt(){return receipt(queue.length,refused,slots,lab.time)},get outcomes(){return slots.map(s=>({kind:s.b.material,visits:s.events,expected:s.expected}))}};requestAnimationFrame(frame);

}
start().catch(e=>{console.error(e);document.getElementById('log').textContent='Não foi possível iniciar o WebGL. Abra o replay verificado abaixo.';document.querySelector('details').open=true;});
