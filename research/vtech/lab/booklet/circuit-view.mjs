import {nativeLattice} from './native-lattice.mjs';
import {canonicalRoomPosition} from '../../papers/umc-course/engine/room-topology.mjs';
// A 3-D *logical* schematic, with the same integer anchors for top/orbit.
// Edges are exactly the flat UMC wiring; they are not track pieces or CAD.
const faces=[[0,1,3,2],[4,5,7,6],[0,1,5,4],[2,3,7,6],[0,2,6,4],[1,3,7,5]];
const shade=['#bdc8c0','#e8ede7','#cad5cd','#aab8af','#d7dfd7','#b8c5bc'];
const v=(x,y,z)=>[x,y,z];
// Frame the complete wiring, including terminals and self-return bends.
// Project that envelope at the current angle and reserve screen space for labels.
function graphFrame(points, radius, height) {
  let left = Infinity, right = -Infinity, near = Infinity, far = -Infinity;
  for (const [x, , z] of points) {
    left = Math.min(left, x);
    right = Math.max(right, x);
    near = Math.min(near, z);
    far = Math.max(far, z);
  }
  const dx = right - left + 2 * radius, dz = far - near + 2 * radius;
  return {
    center: v((left + right) / 2, height / 2, (near + far) / 2),
    fit(w, h, dpr, co, si, cp, sp) {
      const width = Math.abs(co) * dx + Math.abs(si) * dz;
      const depth = Math.abs(si) * dx + Math.abs(co) * dz;
      return Math.min((w - 60 * dpr) / width, (h - 84 * dpr) / (cp * height + sp * depth));
    },
  };
}
export class CircuitView {
 constructor(canvas,onPick){
  this.canvas=canvas;this.onPick=onPick;this.top=false;this.follow=false;this.yaw=-.42;this.pitch=.65;this.zoom=1;this.pan=[0,0];this.pointers=new Map();this.pick=[];
  canvas.style.touchAction='none';
  canvas.addEventListener('wheel',e=>{e.preventDefault();this.changeZoom(Math.exp(-e.deltaY*.0015));},{passive:false});
  canvas.addEventListener('pointerdown',e=>{canvas.setPointerCapture(e.pointerId);if(!this.pointers.size){this.down=[e.clientX,e.clientY];this.moved=false;}else this.moved=true;this.pointers.set(e.pointerId,[e.clientX,e.clientY]);this.pinch=this.distance();});
  canvas.addEventListener('pointermove',e=>{if(!this.pointers.has(e.pointerId))return;const p=this.pointers.get(e.pointerId),dx=e.clientX-p[0],dy=e.clientY-p[1];this.pointers.set(e.pointerId,[e.clientX,e.clientY]);if(Math.hypot(e.clientX-this.down[0],e.clientY-this.down[1])>5)this.moved=true;if(this.pointers.size===2){const d=this.distance();if(d&&this.pinch)this.zoom=Math.max(.5,Math.min(60,this.zoom*d/this.pinch));this.pinch=d;}else if(this.moved){this.follow=false;if(this.top||e.shiftKey){this.pan[0]+=dx;this.pan[1]+=dy;}else{this.yaw+=dx*.009;this.pitch=Math.max(.10,Math.min(1.45,this.pitch+dy*.009));}}this.draw();});
  const up=e=>{const tap=this.pointers.size===1&&!this.moved&&e.type==='pointerup';this.pointers.delete(e.pointerId);this.pinch=this.distance();if(tap){const r=canvas.getBoundingClientRect(),x=(e.clientX-r.left)*canvas.width/r.width,y=(e.clientY-r.top)*canvas.height/r.height;let hit=null,d=Infinity;for(const p of this.pick){const q=Math.hypot(x-p.x,y-p.y);if(q<d&&q<=Math.max(12,p.r)){d=q;hit=p.id;}}if(hit!==null){this.follow=false;this.selected=hit;this.onPick(hit);this.draw();}}};
  canvas.addEventListener('pointerup',up);canvas.addEventListener('pointercancel',up);
 }
 distance(){if(this.pointers.size!==2)return null;const [a,b]=this.pointers.values();return Math.hypot(a[0]-b[0],a[1]-b[1]);}
 setNetwork(n){
  this.n=n;const count=n.initial.length;this.cols=Math.ceil(Math.sqrt(count*1.4));this.rows=Math.ceil(count/this.cols);
  this.points=Array.from({length:count},(_,i)=>v((i%this.cols)*2,0,Math.floor(i/this.cols)*2));
  const terminals=[...new Set(n.wire.filter(x=>x<0))];this.exits=new Map(terminals.map((t,i)=>[t,v((i+1)*2,0,this.rows*2+1)]));
  this.edges=Array.from(n.wire,(dst,index)=>({site:Math.floor(index/3),out:index%3,dst}));
  const anchors = [...this.points, ...this.exits.values()];
  for (const edge of this.edges)
    if (edge.dst >= 0 && (edge.dst >> 1) === edge.site) anchors.push(...this.edgePoints(edge));
  this.macroFrame = graphFrame(anchors, .48, .95);
  this.nativeGraph = count <= 2 ? nativeLattice(n) : null;
  this.nativeFrame = this.nativeGraph && graphFrame(this.nativeGraph.nodes.map(node => node.point), .34, .7);
  this.setNative(false);
 }
 edgePoints(e){const p=this.points[e.site],q=e.dst<0?this.exits.get(e.dst):this.points[e.dst>>1],a=v(p[0]+.48,p[1]+.24,p[2]+(e.out-1)*.32),b=v(q[0]-.48,q[1]+.24,q[2]+(e.dst>=0?(e.dst&1? .22:-.22):0));return e.dst>=0&&(e.dst>>1)===e.site?[a,v(p[0]+1,p[1]+.24,p[2]+1+e.out*.38),v(p[0]-1,p[1]+.24,p[2]+1+e.out*.38),b]:[a,b]}
 reset(){this.selected=null;this.target=this.frame?.center.slice()??v(0,0,0);this.zoom=1;this.pan=[0,0];this.follow=false;this.yaw=-.42;this.pitch=.65;this.draw();}
 changeZoom(f){this.zoom=Math.max(.5,Math.min(60,this.zoom*f));this.draw();}
 setNative(on){this.expanded=Boolean(on&&this.nativeGraph);this.frame=this.expanded?this.nativeFrame:this.macroFrame;this.reset();}
 controlPoint(id){if(!this.expanded)return this.points[id];const e=this.data?.event,p=this.data?.inContact&&e?.site===id&&!e.idle?canonicalRoomPosition(e.room.control,'control'):(this.data?.cursor&1?'L':'S');return this.nativeGraph.byId.get(id+'/'+p)?.point??this.nativeGraph.byId.get(id+'/D')?.point;}
 setTop(on){this.top=on;this.draw();}
 setFollow(on){this.follow=on;if(on&&this.data?.control!=null)this.target=this.controlPoint(this.data.control)?.slice()??this.target;if(on)this.zoom=Math.max(this.zoom,Math.min(20,Math.max(2,this.cols/4)));this.draw();}
 focus(id){if(this.points[id]){this.target=this.controlPoint(id).slice();this.selected=id;this.pan=[0,0];this.zoom=Math.max(2,Math.max(this.cols,this.rows)/3);this.follow=false;this.draw();}}
 update(bits,control,event,cross,cursor,inContact){this.data={bits,control,event,cross,cursor,inContact};if(this.follow&&control!=null)this.target=this.controlPoint(control)?.slice()??this.target;this.draw();}
 resize(){const r=this.canvas.getBoundingClientRect(),d=Math.min(devicePixelRatio,1.5),w=Math.max(240,Math.round(r.width*d)),h=Math.max(220,Math.round(r.height*d));if(this.canvas.width!==w||this.canvas.height!==h){this.canvas.width=w;this.canvas.height=h;}return d;}
 draw(){
  if(!this.n||!this.data)return;if(this.expanded){this.drawNative();return;}const dpr=this.resize(),c=this.canvas,g=c.getContext('2d'),w=c.width,h=c.height,D=this.data,n=this.points.length;
  const yaw=this.top?0:this.yaw,pitch=this.top?Math.PI/2:this.pitch,co=Math.cos(yaw),si=Math.sin(yaw),cp=Math.cos(pitch),sp=Math.sin(pitch),scale=this.zoom*this.frame.fit(w,h,dpr,co,si,cp,sp);
  const project=([X,Y,Z])=>{const x=X-this.target[0],y=Y-this.target[1],z=Z-this.target[2],a=co*x-si*z,b=si*x+co*z;return [w/2+a*scale+this.pan[0],h/2-(cp*y-sp*b)*scale+this.pan[1],sp*y+cp*b]};
  g.fillStyle='#f4f3ef';g.fillRect(0,0,w,h);g.lineCap='round';
  // All wires use the actual indexed outlet/destination. Drawn lines are
  // an abstract relation, never an invented rail, lift, or contact path.
  const drawEdge=(e,active)=>{const pp=this.edgePoints(e).map(project),A=pp.at(-2),B=pp.at(-1);g.beginPath();pp.forEach(([x,y],i)=>i?g.lineTo(x,y):g.moveTo(x,y));g.strokeStyle=active?'#ff5500':'#aab8ae';g.lineWidth=active?3:Math.max(.5,Math.min(1.3,scale/5));g.globalAlpha=active?1:n>100?.12:.65;g.stroke();if(active){const x=B[0]-A[0],y=B[1]-A[1],l=Math.hypot(x,y);if(l>7){const ux=x/l,uy=y/l;g.fillStyle='#ff5500';g.beginPath();g.moveTo(B[0],B[1]);g.lineTo(B[0]-9*ux+4*uy,B[1]-9*uy-4*ux);g.lineTo(B[0]-9*ux-4*uy,B[1]-9*uy+4*ux);g.fill();}}g.globalAlpha=1;};
  for(const e of this.edges)drawEdge(e,false);
  if(D.cross){const e=this.edges[3*D.cross.site+D.cross.out];if(e)drawEdge(e,true);}
  const polys=[];this.pick=[];
  const add=(p,id,bit)=>{const verts=Array.from({length:8},(_,j)=>project(v(p[0]+(j&1?.48:-.48),p[1]+(j&2?.65:0),p[2]+(j&4?.48:-.48))));for(let i=0;i<faces.length;i++){const pp=faces[i].map(j=>verts[j]);polys.push({pp,z:pp.reduce((a,b)=>a+b[2],0)/4,color:bit?'#638cc9':shade[i],id});}if(id>=0){const [x,y]=project([p[0],.4,p[2]]);this.pick.push({id,x,y,r:scale*.7});}};
  for(let i=0;i<n;i++)add(this.points[i],i,D.bits[i]);for(const [id,p] of this.exits)add(p,id,0);
  polys.sort((a,b)=>a.z-b.z);
  for(const p of polys){g.beginPath();p.pp.forEach(([x,y],i)=>i?g.lineTo(x,y):g.moveTo(x,y));g.closePath();g.fillStyle=p.color;g.fill();if(p.id===this.selected||p.id===D.control){g.strokeStyle=p.id===D.control?'#ff5500':'#345a78';g.lineWidth=1.5;g.stroke();}}
  if (scale > 12) {
    g.fillStyle = '#34483f';
    g.font = 11 * dpr + 'px system-ui';
    g.textAlign = 'center';
    const below = .48 * scale * sp * (Math.abs(co) + Math.abs(si)) + 11 * dpr;
    const label = (text, point) => {
      const [x, y] = project(point);
      g.fillText(text, x, y + below);
    };
    this.points.forEach((point, id) => label(String(id), point));
    for (const [id, point] of this.exits) label('exit ' + id, point);
    g.textAlign = 'left';
  }
  // Halo is a locator for the actual control token, not a physical trajectory.
  const marker=(id,color)=>{if(id==null||!this.points[id])return;const [x,y]=project([this.points[id][0],.95,this.points[id][2]]),r=Math.max(5,Math.min(10,scale*.22)),gradient=g.createRadialGradient(x,y,r*.25,x,y,r*3);gradient.addColorStop(0,color+'bb');gradient.addColorStop(1,color+'00');g.fillStyle=gradient;g.fillRect(x-r*3,y-r*3,r*6,r*6);g.beginPath();g.arc(x,y,r,0,Math.PI*2);g.fillStyle=color;g.fill();g.strokeStyle='#fff';g.stroke();};
  marker(D.control,'#ff5500');if(D.event?.who==='helper'||D.event?.who==='both')marker(D.event.site,'#00a9bd');
  g.fillStyle='#293d33';g.font='bold '+12*dpr+'px system-ui';g.textAlign='left';g.fillText((this.top?'Top':'3D')+' · '+n+' exact room IDs · '+this.edges.length+' outlet relations',12,18);g.font=10*dpr+'px system-ui';g.fillText('Logical schematic only · not track placement',12,h-10);
  c.dataset.view=this.top?'top':'3d';c.dataset.roomCount=String(n);c.dataset.edgeCount=String(this.edges.length);c.dataset.control=D.control==null?'':String(D.control);c.dataset.camera=JSON.stringify({yaw:this.yaw,pitch:this.pitch,zoom:this.zoom,follow:this.follow,target:this.target});c.dataset.selected=this.selected==null?'':String(this.selected);
  if(this.pick.length){const p=this.pick.find(k=>k.id===D.control)??this.pick[0];c.dataset.pickProbe=JSON.stringify({x:p.x/w,y:p.y/h,id:p.id});}
 }
 drawNative(){
  const dpr=this.resize(),c=this.canvas,g=c.getContext('2d'),w=c.width,h=c.height,D=this.data,G=this.nativeGraph;
  const yaw=this.top?0:this.yaw,pitch=this.top?Math.PI/2:this.pitch,co=Math.cos(yaw),si=Math.sin(yaw),cp=Math.cos(pitch),sp=Math.sin(pitch),scale=this.zoom*this.frame.fit(w,h,dpr,co,si,cp,sp);
  const P=([X,Y,Z])=>{const x=X-this.target[0],y=Y-this.target[1],z=Z-this.target[2],a=co*x-si*z,b=si*x+co*z;return [w/2+a*scale+this.pan[0],h/2-(cp*y-sp*b)*scale+this.pan[1],sp*y+cp*b]};
  g.fillStyle='#f4f3ef';g.fillRect(0,0,w,h);
  for(const e of G.links){const A=P(G.byId.get(e.from).point),B=P(G.byId.get(e.to).point),on=e.local?D.event?.site===e.site&&D.event.routeIds.includes(e.route):D.cross?.site===e.site&&D.cross.out===e.out;
   g.beginPath();g.moveTo(A[0],A[1]);g.lineTo(B[0],B[1]);g.strokeStyle=on?'#ff5500':e.local?'#b7c5bb':'#557a76';g.lineWidth=on?3:1;g.setLineDash(on?[]:[3,3]);g.stroke();}
  g.setLineDash([]);const polys=[];this.pick=[];
  const colors={'barrel':'#e8b12b','sorter':'#8dcabf','merge':'#b5c3ca','data lever':'#638cc9','phase lever':'#b1c8df'};
  for(const n of G.nodes){const [x,y]=P(n.point);if(n.site!=null)this.pick.push({id:n.site,x,y,r:Math.max(7,scale*.45)});
   if(n.role.startsWith('boundary')){g.fillStyle='#77887e';g.beginPath();g.arc(x,y,2.5,0,Math.PI*2);g.fill();continue;}
   const verts=Array.from({length:8},(_,j)=>P([n.point[0]+(j&1?.34:-.34),n.point[1]+(j&2?.56:0),n.point[2]+(j&4?.34:-.34)]));
   const q=n.local==='D'?D.bits[n.site]:null,color=q!=null?(q?'#638cc9':'#cfd9d2'):colors[n.role];
   for(const f of faces){const pp=f.map(j=>verts[j]);polys.push({pp,z:pp.reduce((a,b)=>a+b[2],0)/4,color});}
  }
  polys.sort((a,b)=>a.z-b.z);for(const p of polys){g.beginPath();p.pp.forEach(([x,y],i)=>i?g.lineTo(x,y):g.moveTo(x,y));g.closePath();g.fillStyle=p.color;g.fill();g.strokeStyle='#74837a';g.lineWidth=.6;g.stroke();}
  if(scale>=10){g.font=10*dpr+'px system-ui';g.fillStyle='#34483f';g.textAlign='center';for(const n of G.nodes){const [x,y]=P(n.point);g.fillText(n.site==null?n.local:(n.site+':'+n.local),x,y+11);}g.textAlign='left';}
  const mark=(site,id,color)=>{const n=G.byId.get(site+'/'+id);if(!n)return;const [x,y]=P([n.point[0],.7,n.point[2]]),r=5,gr=g.createRadialGradient(x,y,1,x,y,18);gr.addColorStop(0,color+'bb');gr.addColorStop(1,color+'00');g.fillStyle=gr;g.fillRect(x-18,y-18,36,36);g.beginPath();g.arc(x,y,r,0,Math.PI*2);g.fillStyle=color;g.fill();};
  if(D.control!=null){const id=D.inContact&&D.event?.site===D.control&&!D.event.idle?canonicalRoomPosition(D.event.room.control,'control'):(D.cursor&1?'L':'S');mark(D.control,id,'#ff5500');}
  if(D.event){const id=canonicalRoomPosition(D.event.room.helper,'helper');mark(D.event.site,id,'#00a9bd');}
  g.fillStyle='#293d33';g.font='bold '+12*dpr+'px system-ui';g.fillText((this.top?'Top':'3D')+' · '+7*this.n.initial.length+' native device sites · '+5*this.n.initial.length+' mergers',12,18);g.font=10*dpr+'px system-ui';g.fillText('Dashed lines: actual logical connections, not solid tracks',12,h-10);
  c.dataset.view=this.top?'top':'3d';c.dataset.roomCount=String(this.n.initial.length);c.dataset.edgeCount=String(this.edges.length);c.dataset.leafCount=String(7*this.n.initial.length);c.dataset.nativeLinks=String(G.links.length);c.dataset.control=D.control==null?'':String(D.control);c.dataset.camera=JSON.stringify({yaw:this.yaw,pitch:this.pitch,zoom:this.zoom,follow:this.follow,target:this.target});
 }

}
