// One placed model, two render modes. No secondary layout, no decorative
// bridges, and no inferred marble trajectory. The amber marker denotes the
// exact semantic boundary event, not a rigid-body position.
import * as THREE from 'three';
import {OrbitControls} from 'three/addons/controls/OrbitControls.js';
import {partProjection} from './bound-scene.mjs';
import {indexVoxelOwners} from './voxel-projector.mjs';
const UNIT=.06;
const pos=p=>new THREE.Vector3(...p).divideScalar(UNIT);
const roleColor=p=>p.name==='TGate'?'#e9ba36':p.name.startsWith('M03')?'#8dc92f':p.name.startsWith('T10')?'#2863bb':p.name==='FerryElevator'?'#146bb3':p.name==='Ramp'?'#ed243b':'#258bd6';
function polygons(record){
 const coords=[],colors=[],c=new THREE.Color();
 for(const f of record.parts){c.set(f.color);for(let k=1;k<f.v.length-1;k++)for(const v of [f.v[0],f.v[k],f.v[k+1]]){coords.push(v.x,v.y,v.z);colors.push(c.r,c.g,c.b);}}
 const g=new THREE.BufferGeometry();g.setAttribute('position',new THREE.Float32BufferAttribute(coords,3));g.setAttribute('color',new THREE.Float32BufferAttribute(colors,3));g.computeVertexNormals();return g;
}
export class CollectorView {
 constructor(canvas,onPick){
  this.canvas=canvas;this.onPick=onPick;this.renderer=new THREE.WebGLRenderer({canvas,antialias:true,alpha:false});this.renderer.setPixelRatio(Math.min(devicePixelRatio,1.5));this.renderer.setClearColor('#f4f3ef');
  this.scene=new THREE.Scene();this.camera=new THREE.PerspectiveCamera(43,1,.1,1000);this.camera.position.set(40,38,40);
  this.controls=new OrbitControls(this.camera,canvas);this.controls.enableDamping=true;this.controls.dampingFactor=.13;this.controls.minDistance=1.1;this.controls.maxDistance=250;
  this.scene.add(new THREE.HemisphereLight(0xffffff,0x536a78,2.3));const light=new THREE.DirectionalLight(0xfff3dc,2.8);light.position.set(-20,60,15);this.scene.add(light);
  this.models=new THREE.Group();this.lattice=new THREE.Group();this.scene.add(this.models,this.lattice);this.lattice.visible=false;
  this.modelMat=new THREE.MeshStandardMaterial({vertexColors:true,roughness:.62,side:THREE.DoubleSide});
  this.cubeGeo=new THREE.BoxGeometry(1,1,1);this.cubeMat=new THREE.MeshStandardMaterial({roughness:.8});
  this.marker=new THREE.Mesh(new THREE.SphereGeometry(.19,20,14),new THREE.MeshBasicMaterial({color:'#ff5500'}));this.marker.renderOrder=6;this.marker.material.depthTest=false;this.scene.add(this.marker);
  const h=document.createElement('canvas');h.width=h.height=128;const ctx=h.getContext('2d'),g=ctx.createRadialGradient(64,64,2,64,64,64);g.addColorStop(0,'rgba(255,85,0,.9)');g.addColorStop(.25,'rgba(255,110,25,.42)');g.addColorStop(1,'rgba(255,140,0,0)');ctx.fillStyle=g;ctx.fillRect(0,0,128,128);
  this.halo=new THREE.Sprite(new THREE.SpriteMaterial({map:new THREE.CanvasTexture(h),transparent:true,depthTest:false,depthWrite:false}));this.halo.scale.set(2.3,2.3,1);this.halo.renderOrder=5;this.scene.add(this.halo);
  this.follow=false;this.mode='models';this.parts=new Map();this.cache=new Map();this.stateKeys=new Map();this.modelObjects=new Map();this.active=null;
  this.resize=new ResizeObserver(()=>this.size());this.resize.observe(canvas);
  let down=null;canvas.addEventListener('pointerdown',e=>down=[e.clientX,e.clientY]);canvas.addEventListener('pointerup',e=>{if(down&&Math.hypot(e.clientX-down[0],e.clientY-down[1])<5)this.pick(e);down=null;});
  this.tick=()=>{this.controls.update();this.renderer.render(this.scene,this.camera);requestAnimationFrame(this.tick);};requestAnimationFrame(this.tick);
 }
 size(){const r=this.canvas.getBoundingClientRect();this.renderer.setSize(r.width,r.height,false);this.camera.aspect=r.width/Math.max(r.height,1);this.camera.updateProjectionMatrix();}
 setAssembly(assembly){
  // Reinitialization changes only retained states, not poses. Rebuild from
  // immutable source on reset; reused projection only when state matches.
  for(const mesh of this.models.children.slice()){mesh.geometry.dispose();this.models.remove(mesh);}
  this.parts.clear();this.cache.clear();this.stateKeys.clear();this.modelObjects.clear();this.assembly=assembly;delete this.canvas.dataset.flight;
  this.sync(true);this.bounds=new THREE.Box3().setFromObject(this.models);this.overview();this.mark(assembly.cursor);
 }
 sync(force=false,dirty=null){
  let changed=false;
  for(const p of (dirty&&!force?[...dirty].map(id=>this.assembly.scenePart(id)):this.assembly.scene())){
   this.parts.set(p.id,p);const k=JSON.stringify(p.state)??'undefined';
   if(!force&&this.stateKeys.get(p.id)===k)continue;
   const r=partProjection(p,{unit:UNIT});this.cache.set(p.id,r);this.stateKeys.set(p.id,k);
   const prior=this.modelObjects.get(p.id);if(prior){prior.geometry.dispose();this.models.remove(prior);}
   const mesh=new THREE.Mesh(polygons(r),this.modelMat);mesh.userData.leaf=p.id;this.models.add(mesh);this.modelObjects.set(p.id,mesh);changed=true;
  }
  if(changed)this.latticeDirty=true;if(this.latticeDirty&&this.mode==='lattice')this.rebuildLattice();
 }
 rebuildLattice(){
  for(const mesh of this.lattice.children.slice()){mesh.dispose();this.lattice.remove(mesh);}
  const {cells,shared}=indexVoxelOwners([...this.cache.values()]);const entries=[...cells.values()];const mesh=new THREE.InstancedMesh(this.cubeGeo,this.cubeMat,entries.length),tr=new THREE.Matrix4(),c=new THREE.Color();
  entries.forEach((v,i)=>{tr.makeTranslation(v.x+.5,v.y+.5,v.z+.5);mesh.setMatrixAt(i,tr);mesh.setColorAt(i,c.set(v.owners.length>1?'#d6b6a5':roleColor(this.parts.get(v.owners[0]))));});
  mesh.instanceMatrix.needsUpdate=true;mesh.instanceColor.needsUpdate=true;mesh.userData.entries=entries;this.lattice.add(mesh);this.latticeDirty=false;
  this.canvas.dataset.voxels=String(entries.length);this.canvas.dataset.sharedVoxels=String(shared);
 }
 view(mode){this.mode=mode;this.models.visible=mode==='models';this.lattice.visible=mode==='lattice';if(mode==='lattice'&&this.latticeDirty)this.rebuildLattice();this.canvas.dataset.mode=mode;}
 mark(cursor,event=null){
  const p=cursor?this.parts.get(cursor.component):this.parts.get(event?.component);
  const frame=cursor?p?.ports[cursor.port]:event?.exitFrame;
  this.marker.visible=this.halo.visible=!!frame;if(!frame)return;
  const v=pos(frame.position);this.marker.position.copy(v);this.halo.position.copy(v);this.active={id:p.id,point:v};
  this.canvas.dataset.cursor=JSON.stringify({component:p.id,position:frame.position,port:cursor?.port??event.output});
  if(this.follow){const d=v.clone().sub(this.controls.target);this.camera.position.add(d);this.controls.target.copy(v);}
 }
 // Marker only: exact source centerline interpolation is not a physical
 // integration. The semantic cursor remains at the entry until commit.
 markPoint(event,point,f){
  const v=pos(point);this.marker.position.copy(v);this.halo.position.copy(v);this.active={id:event.component,point:v};
  this.canvas.dataset.flight=JSON.stringify({component:event.component,input:event.input,output:event.output,fraction:f,position:point});
  if(this.follow){const d=v.clone().sub(this.controls.target);this.camera.position.add(d);this.controls.target.copy(v);}
 }
 update(event,dirty){delete this.canvas.dataset.flight;this.sync(false,dirty);this.mark(this.assembly.cursor,event);}
 focus(id){const obj=this.modelObjects.get(id);if(!obj)return;this.follow=false;const b=new THREE.Box3().setFromObject(obj),center=b.getCenter(new THREE.Vector3()),dir=this.camera.position.clone().sub(this.controls.target).normalize();this.controls.target.copy(center);this.camera.position.copy(center).addScaledVector(dir,Math.max(3,b.getSize(new THREE.Vector3()).length()*2.1));this.onPick(id);}
 overview(){this.follow=false;const center=this.bounds.getCenter(new THREE.Vector3()),size=this.bounds.getSize(new THREE.Vector3()).length();this.controls.target.copy(center);this.camera.position.copy(center).addScaledVector(new THREE.Vector3(1,.9,1).normalize(),size*.87);}
 setFollow(value){this.follow=value;if(value&&this.active){const dir=this.camera.position.clone().sub(this.controls.target).normalize();this.controls.target.copy(this.active.point);this.camera.position.copy(this.active.point).addScaledVector(dir,6);}}
 zoom(k){const d=this.camera.position.clone().sub(this.controls.target);this.camera.position.copy(this.controls.target).addScaledVector(d,k);}
 top(){const d=this.camera.position.distanceTo(this.controls.target);this.camera.position.copy(this.controls.target).add(new THREE.Vector3(0,d,.001));}
 pick(e){const r=this.canvas.getBoundingClientRect(),ray=new THREE.Raycaster();ray.setFromCamera(new THREE.Vector2((e.clientX-r.left)/r.width*2-1,-(e.clientY-r.top)/r.height*2+1),this.camera);const hits=ray.intersectObjects((this.mode==='models'?this.models:this.lattice).children);const hit=hits[0];if(!hit)return;const ids=hit.object.userData.entries?.[hit.instanceId]?.owners??[hit.object.userData.leaf];if(ids.length)this.focus(ids[0]);}
}
