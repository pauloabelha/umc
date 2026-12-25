// L0 conditional centreline backend, reusing the repository's exact compact
// lowering, including its binary fan-in merges and powered-up segments.
// No actual VTech stock elevator or fitted part count is inferred here.
import {connectionSegments,connectionCursor,topDensity} from './compact-top-plan.mjs';
import {hierarchicalVTechLayout} from './hierarchical-vtech-layout.mjs';
const pretty=n=>n.toLocaleString('en-US');
const palette={'powered-up':'#3730A3','descending-ramp':'#547e77','gravity-down':'#869ca2'};
export class RoutedView {
 constructor(cpu,canvas,info){this.cpu=cpu;this.canvas=canvas;this.info=info;this.plan=null;this.progress=1;this.focus=true;this.lastKey=null;}
 init(){if(this.plan)return;this.hierarchy=hierarchicalVTechLayout(this.cpu);this.plan=this.hierarchy.global;this.density=topDensity(this.plan,640,240);this.raster=document.createElement('canvas');this.raster.width=640;this.raster.height=240;const ctx=this.raster.getContext('2d'),im=ctx.createImageData(640,240);for(let i=0;i<this.density.length;i++){const d=Math.min(1,Math.log2(1+this.density[i])/16);im.data[4*i]=Math.round(244-155*d);im.data[4*i+1]=Math.round(243-118*d);im.data[4*i+2]=Math.round(239-115*d);im.data[4*i+3]=255;}ctx.putImageData(im,0,0);}
 update(last,top,progress=1){
  this.init();const site=last?.site??this.plan.n,out=last?.out??0,key=site+':'+out;
  if(key!==this.lastKey){this.lastKey=key;this.segments=connectionSegments(this.plan,site,out);}
  this.progress=progress;const current=connectionCursor(this.segments,progress);
  const rect=this.canvas.getBoundingClientRect(),dpr=Math.min(devicePixelRatio,1.5),w=Math.max(300,Math.round(rect.width*dpr)),h=Math.max(240,Math.round(rect.height*dpr));
  if(this.canvas.width!==w||this.canvas.height!==h){this.canvas.width=w;this.canvas.height=h;}
  const c=this.canvas.getContext('2d');c.fillStyle='#F4F3EF';c.fillRect(0,0,w,h);
  if(top)this.overview(c,w,h,current);else this.detail(c,w,h,current);
  const lifts=this.segments.filter(s=>s.kind==='powered-up'),steps=lifts.reduce((a,s)=>a+s.steps,0),bounds=this.plan.bounds.map(pretty).join(' × ');
  this.info.textContent=(last?'Actual crossing '+last.site+' → '+(last.next<0?'terminal':(last.next>>1)):'Launch → initial instruction')+' · '+lifts.length+' powered lift segment(s), '+pretty(steps)+' ascent cells · '+current.kind+' at ('+current.cell.map(pretty).join(', ')+') · full conditional plan '+pretty(this.plan.routeN)+' global routes / '+bounds+' cells; '+pretty(this.hierarchy.localTransportRuns)+' local transport runs in disjoint room blocks. Axes independently compressed; support, port fit and stock drives unqualified.';
 }
 overview(c,w,h,current){
  const pad=30,x=v=>pad+v/(this.plan.bounds[0]-1)*(w-2*pad),z=v=>pad+v/(this.plan.bounds[2]-1)*(h-2*pad);
  c.drawImage(this.raster,pad,pad,w-2*pad,h-2*pad);
  for(const s of this.segments){c.strokeStyle=palette[s.kind];c.lineWidth=2.2;c.beginPath();c.moveTo(x(s.from[0]),z(s.from[2]));c.lineTo(x(s.to[0]),z(s.to[2]));c.stroke();}
  this.dot(c,x(current.cell[0]),z(current.cell[2]),'#FF5500');c.font='13px system-ui';c.fillStyle='#35483f';c.fillText('FULL ROUTED PLAN · exact X/Z projection, compressed',pad,17);
 }
 detail(c,w,h,current){
  // Orthographic axonometry of exact integer segments. The three axes are
  // independently compressed; the ground plane is a reference, not support CAD.
  const pts=this.segments.flatMap(s=>[s.from,s.to]),minX=Math.min(...pts.map(p=>p[0])),maxX=Math.max(...pts.map(p=>p[0])),maxY=Math.max(...pts.map(p=>p[1]),1),maxZ=Math.max(...pts.map(p=>p[2]),1);
  const dx=Math.max(1,maxX-minX),scaleX=w*.58,scaleY=h*.60,scaleZ=Math.min(w*.24,h*.35);
  const p=([x,y,z])=>[w*.14+(x-minX)/dx*scaleX+z/maxZ*scaleZ,h*.82-y/maxY*scaleY-z/maxZ*scaleZ*.46];
  const ground=[p([minX,0,0]),p([maxX,0,0]),p([maxX,0,maxZ]),p([minX,0,maxZ])];
  c.fillStyle='#E2E6DF';c.strokeStyle='#B8C5BA';c.lineWidth=1;c.beginPath();ground.forEach(([x,y],i)=>i?c.lineTo(x,y):c.moveTo(x,y));c.closePath();c.fill();c.stroke();
  for(let i=0;i<=8;i++){const a=p([minX+i*dx/8,0,0]),b=p([minX+i*dx/8,0,maxZ]);c.beginPath();c.moveTo(...a);c.lineTo(...b);c.stroke();}
  for(const s of this.segments){const a=p(s.from),b=p(s.to);c.strokeStyle=palette[s.kind];c.lineWidth=s.kind==='powered-up'?8:5;c.lineCap='round';c.beginPath();c.moveTo(...a);c.lineTo(...b);c.stroke();if(s.kind==='powered-up'){c.strokeStyle='#C7C4FF';c.lineWidth=1.5;c.beginPath();c.moveTo(...a);c.lineTo(...b);c.stroke();c.fillStyle='#3730A3';c.font='bold 13px system-ui';c.fillText('LIFT ↑',b[0]+7,b[1]+8);}else if(s.kind==='descending-ramp'){const ax=(a[0]+b[0])/2,ay=(a[1]+b[1])/2;c.fillStyle='#547e77';c.font='11px system-ui';c.fillText('↓',ax,ay-5);}}
  // Source/destination ports are on the planned ground boundary. No invented
  // internals for shared-switch stock rooms or passive merges.
  const first=p(pts[0]),end=p(pts.at(-1));this.dot(c,...first,'#547e77');this.dot(c,...end,'#547e77');
  c.fillStyle='#34463d';c.font='12px system-ui';c.fillText('Source port',first[0]-35,first[1]+19);c.fillText('Destination port',end[0]-46,end[1]+19);
  this.dot(c,...p(current.cell),'#FF5500');c.fillStyle='#34463d';c.font='bold 13px system-ui';c.fillText('CONDITIONAL ROUTE · one connection chain',20,22);c.font='11px system-ui';c.fillText('Powered ascent / gravity descent · ground reference, not support design',20,h-12);
 }
 dot(c,x,y,color){if(color==='#FF5500'){const g=c.createRadialGradient(x,y,2,x,y,22);g.addColorStop(0,'rgba(255,85,0,.5)');g.addColorStop(1,'rgba(255,85,0,0)');c.fillStyle=g;c.fillRect(x-22,y-22,44,44);}c.beginPath();c.arc(x,y,6,0,Math.PI*2);c.fillStyle=color;c.fill();c.strokeStyle='white';c.lineWidth=1.5;c.stroke();}
}
