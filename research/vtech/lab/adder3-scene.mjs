// Logical 3-D lattice: every leaf has an injective identity and a room/role
// assignment. Coordinates are for viewing the netlist, NOT stock placement.
// The active cursor and helper positions are observed from Adder3Machine.
import {roleParts,roleIndex,nativeId,partBoxes,partColor} from './crystal-parts.mjs';
const faces=[[0,2,6,4],[1,5,7,3],[0,4,5,1],[2,3,7,6],[0,1,3,2],[4,6,7,5]];
const add=(a,b)=>a.map((v,i)=>v+b[i]);
const midpoint=pts=>pts.reduce((a,p)=>add(a,p),[0,0,0]).map(v=>v/pts.length);
const clamp=(x,a,b)=>Math.max(a,Math.min(b,x));
function boxFaces(center,size,roll=0){const cs=Math.cos(roll),sn=Math.sin(roll);const v=Array.from({length:8},(_,i)=>{const [x,y,z]=size.map((s,j)=>(i>>j&1?.5:-.5)*s);return add(center,[cs*x-sn*y,sn*x+cs*y,z]);});return faces.map(f=>f.map(i=>v[i]));}
const tinted=(hex,k)=>'#'+[1,3,5].map(i=>Math.round(parseInt(hex.slice(i,i+2),16)*k).toString(16).padStart(2,'0')).join('');
export function adderSceneInventory(p){
 const rooms=[],leaves=[],occupied=new Set();
 for(let digit=0;digit<3;digit++){
  const cell=p.cells[digit];
  for(let q=0;q<cell.end-cell.begin;q++){
   const site=cell.begin+q,origin=[digit*23+(q%6)*3.55,0,Math.floor(q/6)*3.55];
   rooms[site]={site,digit,origin,center:add(origin,[1,0,1])};
   for(let r=0;r<7;r++){const role=roleParts[r],point=add(origin,[role.x,0,role.z]),id=nativeId(site,r),key=point.join(',');if(occupied.has(key)||leaves[id])throw Error('Duplicate logical cell');occupied.add(key);
    const cube=boxFaces(point,[.85,.85,.85]);
    const shapes=partBoxes[role.kind].flatMap(([x,y,z,w,h,d,roll=0])=>boxFaces(add(point,[x,y,z]),[w,h,d],roll));
    leaves[id]={id,site,role:r,point,cube,shapes};
   }
  }
 }
 if(leaves.length!==714||rooms.length!==102||leaves.some(x=>!x)||rooms.some(x=>!x))throw Error('Missing logical leaf');
 return {rooms,leaves};
}
export class AdderScene3D{
 constructor(canvas,p,onSelect){this.canvas=canvas;this.p=p;this.onSelect=onSelect;Object.assign(this,adderSceneInventory(p));this.target=[33,0,9.5];this.yaw=.54;this.pitch=.65;this.zoom=1;this.follow=false;this.top=false;this.shapes=false;this.wires=false;this.picked=[];this.m=null;this.selected=null;this.pointers=new Map();this.pinch=null;this.down=null;this.multi=false;this.install();}
 install(){const c=this.canvas;c.addEventListener('wheel',e=>{e.preventDefault();this.changeZoom(Math.exp(-e.deltaY*.002));},{passive:false});c.addEventListener('pointerdown',e=>{c.setPointerCapture(e.pointerId);this.pointers.set(e.pointerId,[e.clientX,e.clientY]);if(this.pointers.size===1){this.down=[e.clientX,e.clientY];this.multi=false;}else{this.multi=true;this.pinch=this.distance();}});
 c.addEventListener('pointermove',e=>{const prev=this.pointers.get(e.pointerId);if(!prev)return;this.pointers.set(e.pointerId,[e.clientX,e.clientY]);if(this.pointers.size===2){const d=this.distance();if(this.pinch>0)this.zoom=clamp(this.zoom*d/this.pinch,.55,28);this.pinch=d;}else if(!this.top){this.yaw+=(e.clientX-prev[0])*.008;this.pitch=clamp(this.pitch+(e.clientY-prev[1])*.008,-1.3,1.4);}this.draw();});
 const release=e=>{const click=e.type==='pointerup'&&!this.multi&&this.down&&Math.hypot(e.clientX-this.down[0],e.clientY-this.down[1])<6;this.pointers.delete(e.pointerId);this.pinch=null;if(click)this.pick(e.clientX,e.clientY);};c.addEventListener('pointerup',release);c.addEventListener('pointercancel',release);}
 distance(){const [a,b]=[...this.pointers.values()];return Math.hypot(a[0]-b[0],a[1]-b[1]);}
 changeZoom(f){this.zoom=clamp(this.zoom*f,.55,28);this.draw();}
 overview(){this.target=[33,0,9.5];this.zoom=1;this.follow=false;this.selected=null;this.draw();}
 focus(site){this.follow=false;this.selected=site;this.target=[...this.rooms[site].center];this.zoom=10;this.draw();}
 setFollow(on){this.follow=on;if(on){this.zoom=Math.max(this.zoom,6);this.center();}this.draw();}
 controlPosition(){if(!this.m)return null;const s=this.m.active,r=roleIndex(this.m.room(s).control,'control');if(!this.m.done&&r>=0)return {site:s,role:r,point:this.leaves[nativeId(s,r)].point};return {site:s,role:null,point:add(this.rooms[s].center,[0,.7,1.55])};}
 center(){const c=this.controlPosition();if(c)this.target=[...c.point];}
 update(m,selected){this.m=m;this.selected=this.follow?selected:this.selected;if(this.follow)this.center();this.draw();}
 pick(cx,cy){const rect=this.canvas.getBoundingClientRect(),x=(cx-rect.left)*this.canvas.width/rect.width,y=(cy-rect.top)*this.canvas.height/rect.height;
 const inside=(poly)=>{let b=false;for(let i=0,j=poly.length-1;i<poly.length;j=i++){const [a,z]=poly[i],[c,d]=poly[j];if((z>y)!==(d>y)&&x<(c-a)*(y-z)/(d-z)+a)b=!b;}return b;};
 const q=this.picked.slice().reverse().find(p=>inside(p.pp));if(!q)return;this.focus(q.site);this.onSelect(q.site,q.role);}
 draw(){if(!this.m||this.canvas.hidden)return;const c=this.canvas.getContext('2d'),rect=this.canvas.getBoundingClientRect(),d=Math.min(devicePixelRatio,1.5),w=Math.max(240,Math.round(rect.width*d)),h=Math.max(240,Math.round(rect.height*d));if(this.canvas.width!==w||this.canvas.height!==h){this.canvas.width=w;this.canvas.height=h;}
 const cs=Math.cos(this.top?0:this.yaw),sn=Math.sin(this.top?0:this.yaw),cp=Math.cos(this.top?Math.PI/2:this.pitch),sp=Math.sin(this.top?Math.PI/2:this.pitch),scale=Math.min(w/75,h/38)*this.zoom;
 const project=([x,y,z])=>{x-=this.target[0];y-=this.target[1];z-=this.target[2];const X=cs*x-sn*z,Z=sn*x+cs*z;return [w/2+X*scale,h/2-(cp*y-sp*Z)*scale,sp*y+cp*Z];};
 c.fillStyle='#f4f3ef';c.fillRect(0,0,w,h);const m=this.m,faces=[],live=this.controlPosition(),states=this.rooms.map(r=>m.room(r.site));
 const visibleLeaves=[];
 for(const leaf of this.leaves){const pp=project(leaf.point);if(pp[0]<-3*scale||pp[0]>w+3*scale||pp[1]<-3*scale||pp[1]>h+3*scale)continue;visibleLeaves.push(leaf.id);const r=roleParts[leaf.role],state=states[leaf.site],bit=r.id==='mouth'?state.bit:r.id==='control-phase'?state.cPhase:r.id==='helper-phase'?state.hPhase:0;
  const color=this.shapes?partColor(r,bit):r.id==='barrel'?'#eabf55':r.kind==='sorter'?'#a5bfae':bit?'#2563eb':'#d5dfd7';
  // Explicit LOD: source silhouettes only at close zoom; same stable IDs.
  const polys=this.shapes&&scale>8?leaf.shapes:leaf.cube;
  for(let i=0;i<polys.length;i++){const pp=polys[i].map(project);if(pp.every(p=>p[0]<0)||pp.every(p=>p[0]>w)||pp.every(p=>p[1]<0)||pp.every(p=>p[1]>h))continue;faces.push({pp,depth:midpoint(pp)[2],color:tinted(color,[.83,.88,.72,1,.78,.93][i%6]),site:leaf.site,role:leaf.role});}
 }
 faces.sort((a,b)=>a.depth-b.depth);this.picked=faces;
 for(const f of faces){c.beginPath();f.pp.forEach(([x,y],i)=>i?c.lineTo(x,y):c.moveTo(x,y));c.closePath();c.fillStyle=f.color;c.fill();if(scale>9){c.strokeStyle='rgba(44,63,52,.12)';c.lineWidth=.6;c.stroke();}}
 // Logical wire annotation, never a shape/voxel. Draw only the actual last
 // wire, not invented inter-component geometry.
 if(this.wires&&m.last?.next>=0){const a=project(this.rooms[m.last.site].center),b=project(this.rooms[m.last.next>>1].center);c.save();c.setLineDash([4*d,5*d]);c.strokeStyle='#ff5500';c.lineWidth=1.5*d;c.beginPath();c.moveTo(...a.slice(0,2));c.lineTo(...b.slice(0,2));c.stroke();c.restore();}
 function dot(point,color){const [x,y]=project(point);const rgb=color==='#ff5500'?'255,85,0':'0,200,255',g=c.createRadialGradient(x,y,1,x,y,20*d);g.addColorStop(0,'rgba('+rgb+',.55)');g.addColorStop(1,'rgba('+rgb+',0)');c.fillStyle=g;c.fillRect(x-20*d,y-20*d,40*d,40*d);c.beginPath();c.arc(x,y,5*d,0,2*Math.PI);c.fillStyle=color;c.fill();c.strokeStyle='#fff';c.lineWidth=1.3*d;c.stroke();}
 if(!m.done)dot(add(live.point,[0,.55,0]),'#ff5500');
 if(m.event&&(m.event.who==='helper'||m.event.who==='both')){const r=roleIndex(m.event.room.helper,'helper');if(r>=0)dot(add(this.leaves[nativeId(m.event.site,r)].point,[0,.55,0]),'#00c8ff');}
 c.font='bold '+12*d+'px system-ui';c.fillStyle='#253931';c.fillText('L1 logical 3D · 714 primitive sites',12*d,20*d);c.font=11*d+'px system-ui';c.fillText(this.follow?'Following room #'+live.site:this.selected!==null?'Room #'+this.selected+' selected':'Tap a leaf · drag to orbit · pinch to zoom',12*d,36*d);
 for(let k=0;k<3;k++){const [x,y]=project([k*23+9,0,-1.4]);if(x>=15&&x<=w-65&&y>=44&&y<=h-22){c.font='bold '+11*d+'px system-ui';c.fillStyle='#315e50';c.fillText('Digit '+k,x,y);}}
 c.fillStyle='#64766d';c.font=10*d+'px system-ui';c.fillText('Not a stock-part placement · L0 open',12*d,h-10*d);
 this.canvas.dataset.leafCount=String(this.leaves.length);this.canvas.dataset.visibleLeafCount=String(visibleLeaves.length);this.canvas.dataset.camera=JSON.stringify({target:this.target,zoom:this.zoom,follow:this.follow,top:this.top});this.canvas.dataset.control=JSON.stringify({site:live.site,role:live.role,point:live.point,screen:project(live.point).slice(0,2),viewport:[w,h]});
 }
}
