import * as THREE from 'three';
import {sampledCenterCell} from '../../../src/simulator/active-cell.js';

// Pure observer: one small overlay, never part of a physical body or an execution.
const edges=[[0,1],[0,2],[0,4],[1,3],[1,5],[2,3],[2,6],[3,7],[4,5],[4,6],[5,7],[6,7]];
export class TraversalOverlay {
 constructor(viewport,unit){
  this.viewport=viewport;this.unit=unit;this.path=[];this.cell=null;
  this.canvas=document.createElement('canvas');this.canvas.className='traversal-overlay';this.canvas.setAttribute('aria-hidden','true');
  viewport.append(this.canvas);this.ctx=this.canvas.getContext('2d');
 }
 reset(){this.path=[];this.cell=null;this.position=null;}
 observe(current,mode,cellSide){
  if(!current?.position?.every(Number.isFinite))return;
  this.position=current.position.map(x=>x/this.unit);
  const side=cellSide||this.unit;this.side=side/this.unit;
  this.cell=mode==='semantic'&&current.cell?current.cell:sampledCenterCell(current.position,side);
  this.source=mode==='semantic'?(current.cell?'Declared semantic cell':'Reference cell at semantic port'):'Measured centre · reference cell';
  if(mode==='physical'&&current.cell)this.source='Measured centre · lattice cell';
  this.mode=mode;
  const prev=this.path.at(-1);
  if(!prev||Math.hypot(...prev.map((x,i)=>x-this.position[i]))>.035){
   this.path.push(this.position);if(this.path.length>90)this.path.shift();
  }
 }
 draw(camera,enabled=true){
  const w=this.viewport.clientWidth,h=this.viewport.clientHeight,ratio=Math.min(devicePixelRatio,1.5);
  if(this.canvas.width!==Math.round(w*ratio)||this.canvas.height!==Math.round(h*ratio)){this.canvas.width=Math.round(w*ratio);this.canvas.height=Math.round(h*ratio);}
  const ctx=this.ctx;ctx.setTransform(ratio,0,0,ratio,0,0);ctx.clearRect(0,0,w,h);
  if(!enabled||!this.position)return;
  const project=p=>{const v=new THREE.Vector3(...p).project(camera);return v.z>1||v.z< -1?null:[(v.x*.5+.5)*w,(.5-v.y*.5)*h];};
  const color=this.mode==='semantic'?'#087c93':'#b64c14';
  ctx.strokeStyle=color;ctx.fillStyle=color;ctx.lineWidth=2;ctx.lineJoin='round';
  // Port checkpoints are dots, not an invented continuous semantic trajectory.
  if(this.mode==='semantic'){
   for(const v of this.path){const p=project(v);if(!p)continue;ctx.globalAlpha=.45;ctx.beginPath();ctx.arc(...p,3,0,Math.PI*2);ctx.fill();}
  }else{
   ctx.globalAlpha=.58;for(let i=1;i<this.path.length;i++){const a=project(this.path[i-1]),b=project(this.path[i]);if(!a||!b)continue;ctx.beginPath();ctx.moveTo(...a);ctx.lineTo(...b);ctx.stroke();}
  }
  ctx.globalAlpha=.95;
  if(this.cell){const corners=Array.from({length:8},(_,i)=>project(this.cell.map((v,j)=>(v+((i>>j)&1))*this.side)));
   for(const [a,b] of edges){if(!corners[a]||!corners[b])continue;ctx.beginPath();ctx.moveTo(...corners[a]);ctx.lineTo(...corners[b]);ctx.stroke();}
  }
  const p=project(this.position);if(p){ctx.lineWidth=2.5;ctx.beginPath();ctx.arc(...p,10,0,Math.PI*2);ctx.stroke();ctx.fillStyle='#fff';ctx.beginPath();ctx.arc(...p,3,0,Math.PI*2);ctx.fill();}
  ctx.globalAlpha=1;
 }
}
