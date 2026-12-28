import * as T from 'three';
import {mergeGeometries} from 'three/addons/utils/BufferGeometryUtils.js';
import {cells as occupiedCells} from '../part-view.mjs';
import {OrbitControls} from 'three/addons/controls/OrbitControls.js';
import {SoftwareRenderer} from '../../software-renderer.mjs';

const vec = (x=0,y=0,z=0)=>new T.Vector3(x,y,z);
const paint = color=>new T.MeshStandardMaterial({color,roughness:.54,side:T.DoubleSide});
const center = node=>new T.Box3().setFromObject(node).getCenter(vec());

function collider(shape) {
  let geom;
  if (shape.size) geom=new T.BoxGeometry(...shape.size);
  else {
    geom=new T.BufferGeometry();
    geom.setAttribute('position',new T.Float32BufferAttribute(shape.vertices,3));
    geom.setIndex(shape.indices);
    geom.computeVertexNormals();
  }
  const mesh=new T.Mesh(geom,paint(shape.color));
  mesh.position.set(...shape.position);
  if (shape.rotation) mesh.quaternion.set(...shape.rotation);
  else mesh.rotation.set(0,shape.yaw??0,shape.roll,'YXZ');
  return mesh;
}

// Mark only cells intersected by a real collider face, in the owner's local
// frame. The tray carries its sampled shell through the same hinge transform.
function shell(node,software) {
  const pitch=.18, material=node.children[0].material;
  const surfaces=node.children.map(mesh=>{
    mesh.updateMatrix();
    return mesh.geometry.toNonIndexed().applyMatrix4(mesh.matrix);
  });
  const merged=mergeGeometries(surfaces);
  const cells=occupiedCells(merged,pitch);
  merged.dispose(); surfaces.forEach(g=>g.dispose());
  const cube=new T.BoxGeometry(...Array(3).fill(.91*pitch));
  if (software) {
    const group=new T.Group();
    for (const p of cells) {
      const mesh=new T.Mesh(cube,material);
      mesh.position.copy(p); group.add(mesh);
    }
    return group;
  }
  const batch=new T.InstancedMesh(cube,material,cells.length);
  cells.forEach((p,i)=>batch.setMatrixAt(i,new T.Matrix4().makeTranslation(p)));
  return batch;
}

export function createScene(stage,board,rig,onFocus) {
  let renderer;
  try { renderer=new T.WebGLRenderer({antialias:true,preserveDrawingBuffer:true}) }
  catch { renderer=new SoftwareRenderer() }
  renderer.setPixelRatio(Math.min(devicePixelRatio,1.5));
  const canvas=renderer.domElement;
  canvas.setAttribute('aria-label','Live '+board.id+' model. Drag to orbit, tap a component to focus.');
  stage.append(canvas);
  const scene=new T.Scene(), camera=new T.OrthographicCamera(-1,1,1,-1,.01,100);
  scene.background=new T.Color('#f5f4ee');
  scene.add(new T.HemisphereLight(0xfffbf4,0xb4b7af,2.3));
  const light=new T.DirectionalLight(0xffffff,2.2);
  light.position.set(-4,7,3); scene.add(light);
  const orbit=new OrbitControls(camera,canvas);
  orbit.enablePan=false; orbit.minZoom=.6; orbit.maxZoom=6;
  const model=new T.Group(); scene.add(model);
  const leaves=board.children.map(({id,kind})=>{
    const node=new T.Group(), actual=new T.Group();
    const shapes=rig.geometry.filter(s=>s.id===id);
    for (const s of shapes) actual.add(collider(s));
    model.add(node); node.add(actual);
    return {id,kind,node,actual,moving:shapes.some(s=>s.moving)};
  });
  canvas.dataset.owners=leaves.map(l=>l.id).join(' ');
  const balls=['B','C'].map(material=>{
    const color=material==='C'?'#ec5728':'#00a7c6';
    const mesh=new T.Mesh(new T.SphereGeometry(rig.radius,28,20),paint(color));
    mesh.visible=false; scene.add(mesh);
    const halo=document.createElement('span');
    halo.className='mechanism-halo'; halo.style.color=color;
    stage.append(halo);
    return {material,mesh,halo};
  });
  let width=0,height=0,flat=false,follow=false,focus=null;
  function draw() {
    if (!width || !height) return;
    if (renderer.isSoftware) renderer.lastRender=0;
    renderer.render(scene,camera);
    for (const {mesh,halo} of balls) {
      halo.hidden=!mesh.visible;
      if (!mesh.visible) continue;
      const p=mesh.position.clone().project(camera);
      const d=2*rig.radius*width*camera.zoom/(camera.right-camera.left)+12;
      Object.assign(halo.style,{width:d+'px',height:d+'px',left:(p.x+1)*width/2+'px',top:(1-p.y)*height/2+'px'});
    }
  }
  orbit.addEventListener('change',draw);
  const bounds=new T.Box3().setFromObject(model), home=bounds.getCenter(vec());
  const direction=()=>flat?(board.id==='merge0'?vec(0,1,.0001):vec(0,0,1)):
    board.id==='merge0'?vec(3,9,11):board.id==='X'?vec(3,4,12):vec(4,5,12);
  function fit() {
    if (!width || !height) return;
    camera.position.copy(home).addScaledVector(direction().normalize(),18);
    camera.lookAt(home);
    camera.zoom=1;
    orbit.target.copy(home); orbit.update(); camera.updateMatrixWorld();
    const extent=bounds.clone().applyMatrix4(camera.matrixWorldInverse).getSize(vec());
    const y=Math.max(3.4,extent.y,extent.x*height/width)*.6, x=y*width/height;
    Object.assign(camera,{left:-x,right:x,top:y,bottom:-y});
    camera.updateProjectionMatrix(); draw();
  }
  const resize=new ResizeObserver(()=>{
    width=stage.clientWidth; height=stage.clientHeight;
    if (width&&height) {renderer.setSize(width,height,false);fit()}
  });
  resize.observe(stage);
  function shift(p) {
    camera.position.add(p.clone().sub(orbit.target));
    orbit.target.copy(p); orbit.update();
  }
  function select(leaf) {
    focus=leaf; canvas.dataset.focus=leaf?.id??'';
    if (leaf) {
      shift(center(leaf.actual));
      camera.zoom=1.65; camera.updateProjectionMatrix();
    } else fit();
    onFocus(leaf);
    draw();
  }
  let down;
  canvas.addEventListener('pointerdown',e=>{down=[e.clientX,e.clientY]});
  canvas.addEventListener('pointerup',e=>{
    if (!down || Math.hypot(e.clientX-down[0],e.clientY-down[1])>5) return;
    const r=canvas.getBoundingClientRect(), ray=new T.Raycaster();
    ray.setFromCamera({x:2*(e.clientX-r.left)/r.width-1,y:1-2*(e.clientY-r.top)/r.height},camera);
    const hit=ray.intersectObjects(leaves.flatMap(l=>l.actual.children),false)[0];
    const leaf=hit && leaves.find(l=>l.actual===hit.object.parent);
    select(leaf===focus?null:leaf);
  });
  return {
    fit:()=>select(null),
    focus:id=>select(leaves.find(l=>l.id===id)),
    follow(value){follow=value},
    flat(value){flat=value;orbit.enableRotate=!flat;select(null)},
    blocks(value) {
      let count=0;
      for (const leaf of leaves) {
        if (!leaf.cubes && value) {
          leaf.cubes=shell(leaf.actual,renderer.isSoftware);
          leaf.node.add(leaf.cubes);
        }
        leaf.actual.visible=!value;
        if (leaf.cubes) {leaf.cubes.visible=value; count+=leaf.cubes.count??leaf.cubes.children.length}
      }
      canvas.dataset.cells=value?count:0;
      draw();
    },
    update(snapshot) {
      const {active,pose}=snapshot;
      for (const leaf of leaves) {
        if (leaf.moving) {
          leaf.node.position.set(...(pose?.position??[0,0,0]));
          leaf.node.quaternion.set(...(pose?.rotation??[0,0,0,1]));
        }
        for (const mesh of leaf.actual.children)
          mesh.material.emissive.set(leaf.id===active?'#645017':'#000000');
      }
      for (const {material,mesh} of balls) {
        const marble=snapshot.balls.find(b=>b.material===material);
        mesh.visible=!!marble;
        if (!marble) continue;
        // A semantic token sits at a leaf marker. Only the physical solver
        // supplies continuous positions. Neither path interpolates motion.
        if (marble.position) mesh.position.set(...marble.position);
        else {
          const leaf=leaves.find(l=>l.id===active);
          mesh.position.copy(center(leaf.actual));
          if (snapshot.balls.length===2) mesh.position.x+=material==='C'?.3:-.3;
        }
      }
      const target=balls.findLast(b=>b.mesh.visible);
      if (follow&&target) shift(target.mesh.position);
      draw();
    },
    dispose() {
      resize.disconnect(); orbit.dispose();
      scene.traverse(n=>{n.geometry?.dispose();n.material?.dispose();if(n.isInstancedMesh)n.dispose()});
      renderer.dispose(); stage.replaceChildren();
    }
  };
}
