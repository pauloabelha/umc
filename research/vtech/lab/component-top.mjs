// Read-only orthographic projection of the *same* scene descriptors used by
// the 3D lesson renderer. No fabricated rails, no steering, no hidden logic.
import * as THREE from 'three';
import {multiply} from '../../../src/geometry/transforms.js';
import {sampledCenterCell} from '../../../src/simulator/active-cell.js';
const v=p=>new THREE.Vector3(...p),q=p=>new THREE.Quaternion(...p);
const matrix=(position,rotation)=>new THREE.Matrix4().compose(v(position),q(rotation),new THREE.Vector3(1,1,1));
const boxFaces=[[0,1,3,2],[4,6,7,5],[0,4,5,1],[2,3,7,6],[0,2,6,4],[1,5,7,3]];
function localFaces(shape,m,faces){
 if(shape.kind==='compound'){for(const c of shape.children)localFaces(c.shape,m.clone().multiply(matrix(c.position,c.rotation)),faces);return;}
 if(shape.kind==='sphere'){faces.push({centre:new THREE.Vector3().applyMatrix4(m),radius:shape.radius});return;}
 let vertices,polygons;
 if(shape.kind==='box'){vertices=Array.from({length:8},(_,i)=>new THREE.Vector3(...shape.size.map((s,j)=>s*.5*((i>>j)&1?1:-1))).applyMatrix4(m));polygons=boxFaces;}
 else if(shape.kind==='trimesh'){vertices=[];for(let i=0;i<shape.vertices.length;i+=3)vertices.push(v(shape.vertices.slice(i,i+3)).applyMatrix4(m));polygons=[];for(let i=0;i<shape.indices.length;i+=3)polygons.push(shape.indices.slice(i,i+3));}
 else throw Error('Unsupported model shape '+shape.kind);
 for(const poly of polygons)faces.push({points:poly.map(i=>vertices[i])});
}
export class ComponentTop {
 constructor(canvas,run){this.canvas=canvas;this.run=run;this.parts=run.scene.bodies.filter(s=>s.id!==run.exp.marble.id).map(body=>{const faces=[];localFaces(body.shape,new THREE.Matrix4(),faces);return {body,faces};});this.ids=this.parts.map(p=>p.body.id);this.draw();}
 draw(){
  const s=this.run.state,c=s.current,canvas=this.canvas,ctx=canvas.getContext('2d'),w=canvas.width,h=canvas.height;
  const shapes=[],bounds=new THREE.Box3();
  for(const {body,faces} of this.parts){
   // The semantic hinge pose has the same rule as circuits-app. At a
   // semantic step, driven lifts use their declared initial pose, not physics.
   let rotation=body.rotation,position=body.position;
   if(body.hinge){const bit=s.componentStates?.[body.id.split('/')[0]],angle=bit==='left'?body.hinge.limits[0]:bit==='right'?body.hinge.limits[1]:body.hinge.angle;
    rotation=multiply(rotation,[...body.hinge.axis.map(a=>a*Math.sin(angle/2)),Math.cos(angle/2)]);}
   const m=matrix(position,rotation),active=c.component&&(body.id===c.component||body.id.startsWith(c.component+'/'));
   for(const face of faces){
    if(face.points){const points=face.points.map(p=>p.clone().applyMatrix4(m));for(const p of points)bounds.expandByPoint(p);shapes.push({points,y:points.reduce((a,p)=>a+p.y,0)/points.length,color:typeof body.color==='number'?'#'+new THREE.Color(body.color).getHexString():body.color,active});}
    else{const centre=face.centre.clone().applyMatrix4(m),r=face.radius;bounds.expandByPoint(centre.clone().addScalar(-r));bounds.expandByPoint(centre.clone().addScalar(r));shapes.push({centre,r,y:centre.y,color:typeof body.color==='number'?'#'+new THREE.Color(body.color).getHexString():body.color,active});}
   }
  }
  const pos=v(c.position);bounds.expandByPoint(pos);const size=bounds.getSize(new THREE.Vector3()),centre=bounds.getCenter(new THREE.Vector3()),scale=Math.min((w-28)/Math.max(size.x,.01),(h-28)/Math.max(size.z,.01)),X=x=>w/2+(x-centre.x)*scale,Z=z=>h/2+(z-centre.z)*scale;
  ctx.fillStyle='#eaf0e6';ctx.fillRect(0,0,w,h);
  shapes.sort((a,b)=>a.y-b.y);for(const f of shapes){ctx.beginPath();if(f.points){for(let i=0;i<f.points.length;i++){const p=f.points[i];if(i===0)ctx.moveTo(X(p.x),Z(p.z));else ctx.lineTo(X(p.x),Z(p.z));}ctx.closePath();}else ctx.arc(X(f.centre.x),Z(f.centre.z),f.r*scale,0,Math.PI*2);ctx.fillStyle=f.color||'#a8b4a0';ctx.fill();if(f.active){ctx.strokeStyle='#80531b';ctx.lineWidth=2;ctx.stroke();}}
  const side=(this.run.exp.circuit.lattice?.cellSize??.06)*this.run.exp.circuit.scale,cell=c.cell??sampledCenterCell(c.position,side);
  if(cell){ctx.strokeStyle='#a86115';ctx.lineWidth=2;ctx.strokeRect(X(cell[0]*side),Z(cell[2]*side),side*scale,side*scale);}
  ctx.beginPath();ctx.arc(X(pos.x),Z(pos.z),Math.max(4,Math.min(9,this.run.exp.marble.radius*this.run.exp.circuit.scale*scale)),0,Math.PI*2);ctx.fillStyle='#c48a30';ctx.fill();ctx.strokeStyle='#273e3b';ctx.lineWidth=2;ctx.stroke();
  return {cell,source:c.cell?'Declared semantic cell':'Reference cell at semantic port',active:c.component??s.result?.component??'terminal',parts:this.ids.length};
 }
}
