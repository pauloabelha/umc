import * as THREE from 'three';
// A local CPU view of the very same scene graph. No physics or game behavior
// is computed here; it is a conservative visual fallback for missing WebGL.
export class SoftwareRenderer {
 constructor(){this.domElement=document.createElement('canvas');this.ctx=this.domElement.getContext('2d');this.shadowMap={enabled:false};this.w=1;this.h=1;this.ratio=1;this.isSoftware=true;this.lastRender=0;}
 setPixelRatio(r){this.ratio=Math.min(r,1.5)}
 setSize(w,h){this.w=w;this.h=h;this.domElement.width=w*this.ratio;this.domElement.height=h*this.ratio;this.domElement.style.width=w+'px';this.domElement.style.height=h+'px';}
 render(scene,camera){const now=performance.now();if(now-this.lastRender<45)return;this.lastRender=now;const ctx=this.ctx;ctx.setTransform(this.ratio,0,0,this.ratio,0,0);const w=this.w,h=this.h;
  let bg=ctx.createLinearGradient(0,0,w,h);bg.addColorStop(0,'#faf9f2');bg.addColorStop(1,'#dedfd5');ctx.fillStyle=bg;ctx.fillRect(0,0,w,h);scene.updateMatrixWorld(true);camera.updateMatrixWorld(true);
  const draw=[];const project=v=>{let p=v.clone().project(camera);return [(p.x*.5+.5)*w,(-p.y*.5+.5)*h,p.z];};const eye=camera.position;const light=new THREE.Vector3(-.5,1,.4).normalize();
  scene.traverse(o=>{if(!o.isMesh||!o.visible||o.material?.visible===false||o.geometry.type==='PlaneGeometry'||o.geometry.type==='TorusGeometry')return;let parent=o.parent;while(parent){if(!parent.visible)return;parent=parent.parent}
    const col=o.material.color||new THREE.Color('#999');const pos=o.geometry.attributes.position;if(!pos)return;
    if(o.geometry.type==='SphereGeometry'){let center=new THREE.Vector3().setFromMatrixPosition(o.matrixWorld);let r=o.geometry.parameters.radius;let right=new THREE.Vector3(1,0,0).applyQuaternion(camera.quaternion).multiplyScalar(r);let a=project(center),b=project(center.clone().add(right));let radius=Math.hypot(a[0]-b[0],a[1]-b[1]);if(a[2]>1||radius<1)return;draw.push({z:a[2],sphere:a,radius,col});return;}
    // Boxes remain their exact extents; use six quads rather than thousands of cosmetic bevel triangles.
    let verts,faces;if(o.geometry.type==='BoxGeometry'||o.geometry.type==='RoundedBoxGeometry'){o.geometry.computeBoundingBox();const b=o.geometry.boundingBox;verts=[[b.min.x,b.min.y,b.min.z],[b.max.x,b.min.y,b.min.z],[b.max.x,b.max.y,b.min.z],[b.min.x,b.max.y,b.min.z],[b.min.x,b.min.y,b.max.z],[b.max.x,b.min.y,b.max.z],[b.max.x,b.max.y,b.max.z],[b.min.x,b.max.y,b.max.z]];faces=[[0,3,2,1],[4,5,6,7],[0,4,7,3],[1,2,6,5],[3,7,6,2],[0,1,5,4]];}
    else{verts=Array.from({length:pos.count},(_,i)=>[pos.getX(i),pos.getY(i),pos.getZ(i)]);let ix=o.geometry.index?.array||Array.from({length:pos.count},(_,i)=>i);faces=[];for(let j=0;j<ix.length;j+=3)faces.push([ix[j],ix[j+1],ix[j+2]]);}
    const vw=verts.map(v=>new THREE.Vector3(...v).applyMatrix4(o.matrixWorld));const pp=vw.map(project);
    for(const f of faces){const a=vw[f[0]],b=vw[f[1]],c=vw[f[2]],norm=b.clone().sub(a).cross(c.clone().sub(a)).normalize();const facing=norm.dot(eye.clone().sub(a));if(facing<=0&&!o.material.wireframe)continue;const p=f.map(i=>pp[i]);if(p.some(v=>v[2]>1))continue;const intensity=.58+.42*Math.max(0,norm.dot(light)),color=col.clone().multiplyScalar(intensity).getStyle();draw.push({z:p.reduce((a,b)=>a+b[2],0)/p.length,p,color,wire:o.material.wireframe});}
  });draw.sort((a,b)=>b.z-a.z);
  for(const f of draw){if(f.sphere){const [x,y]=f.sphere,r=f.radius,gr=ctx.createRadialGradient(x-r*.35,y-r*.45,r*.04,x,y,r);gr.addColorStop(0,'#fff9');gr.addColorStop(.14,f.col.clone().lerp(new THREE.Color('#fff'),.55).getStyle());gr.addColorStop(.55,f.col.getStyle());gr.addColorStop(1,f.col.clone().multiplyScalar(.42).getStyle());ctx.fillStyle=gr;ctx.beginPath();ctx.arc(x,y,r,0,Math.PI*2);ctx.fill();ctx.strokeStyle='#24363040';ctx.stroke();continue;}ctx.beginPath();ctx.moveTo(f.p[0][0],f.p[0][1]);for(const p of f.p.slice(1))ctx.lineTo(p[0],p[1]);ctx.closePath();if(!f.wire){ctx.fillStyle=f.color;ctx.fill();ctx.strokeStyle=f.color;ctx.lineWidth=.35;ctx.stroke()}else{ctx.strokeStyle='#22483d';ctx.lineWidth=.8;ctx.stroke()}}
 }
}
