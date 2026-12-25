import {elaborateRoom,nativeEventPath,canonicalRoomPosition} from './room-topology.mjs';
import M09 from './part-sprites/M09.png';
import M18 from './part-sprites/M18.png';
import T08 from './part-sprites/T08.png';
import T06 from './part-sprites/T06.png';
import B01 from './part-sprites/B01.png';
import P01 from './part-sprites/P01.png';
const urls={M09,M18,T08,T06,B01,P01},colors={barrel:'#8dc92f',sorter:'#f3c22b','phase lever':'#2563EB','data lever':'#2563EB',merge:'#8fa6b7','boundary inlet':'#9aaea3','boundary exit':'#9aaea3'};
const rails={'powered-up':'#3730A3','descending-ramp':'#d85044','gravity-down':'#258bd6'};
export class RoomAssemblyView {
 constructor(canvas,info){this.canvas=canvas;this.info=info;this.layout=elaborateRoom();this.stride=this.layout.bounds[0]+8;this.images={};for(const [id,url] of Object.entries(urls)){const im=new Image();im.src=url;this.images[id]=im;}this.sprite=true;}
 draw(site,state,event,sprite=true){
  const c=this.canvas.getContext('2d'),rect=this.canvas.getBoundingClientRect(),d=Math.min(devicePixelRatio,1.5),w=Math.max(300,Math.round(rect.width*d)),h=Math.max(240,Math.round(rect.height*d)),L=this.layout;
  if(this.canvas.width!==w||this.canvas.height!==h){this.canvas.width=w;this.canvas.height=h;}c.fillStyle='#F4F3EF';c.fillRect(0,0,w,h);
  const sx=(w-100)/L.bounds[0],sy=(h*.58)/L.bounds[1],sz=Math.min(110,w*.15)/L.bounds[2],P=([x,y,z])=>[30+x*sx+z*sz,h*.77-y*sy-z*sz*.34];
  const active=event?new Set(nativeEventPath(L,event)):new Set(),control=canonicalRoomPosition(state.control,'control'),helper=canonicalRoomPosition(state.helper,'helper');
  c.fillStyle='#E3E7DF';c.strokeStyle='#BEC8BC';c.lineWidth=1;c.beginPath();for(const [i,p] of [[0,0,0],[L.bounds[0],0,0],[L.bounds[0],0,L.bounds[2]],[0,0,L.bounds[2]]].entries()){const [x,y]=P(p);i?c.lineTo(x,y):c.moveTo(x,y);}c.closePath();c.fill();c.stroke();
  // Every line derives from a unique manifest route segment. Inactive lines
  // remain visible, not hidden connections. Sources/destination ports are exact.
  for(const r of L.routes){const on=active.has(r.id);for(const s of r.segments){const a=P(s.from),b=P(s.to);c.globalAlpha=on?1:.19;c.strokeStyle=rails[s.kind];c.lineWidth=on?5:2;c.lineCap='round';c.beginPath();c.moveTo(...a);c.lineTo(...b);c.stroke();if(on&&s.kind!=='powered-up'){const mid=[(a[0]+b[0])/2,(a[1]+b[1])/2];this.icon(c,s.kind==='descending-ramp'?'T08':'T06',mid[0],mid[1],Math.min(22,w/38),sprite,rails[s.kind]);}if(on){c.fillStyle=rails[s.kind];c.font='10px system-ui';if(s.kind==='powered-up')c.fillText('↑ powered lift',a[0]+4,b[1]+13);}}
   c.globalAlpha=on?1:.75;const lift=P(r.segments[0].from);this.icon(c,'M09',lift[0],lift[1]-20,Math.min(30,w/25),sprite,rails['powered-up']);c.globalAlpha=1;
  }
  // Reference base tiles anchor each component; the model is an exact
  // connected logical candidate with physical support/fit still open.
  const size=Math.min(42,w/19);
  for(const p of L.pieces){
   const [x,y]=P(p.anchor),boundary=p.role.startsWith('boundary');
   if(!boundary){c.fillStyle='#cdd6ce';c.fillRect(x-size/2,y+1,size,7);this.icon(c,'P01',x,y+3,size*.62,sprite,'#cdd6ce');}
   const model=p.stock==='M-18'?'M18':p.stock==='M-56'?'M56':p.role.includes('lever')?'lever':p.role==='merge'?'merge':null;
   const bit=p.id==='D'?state.bit:p.id==='C'?state.cPhase:p.id==='H'?state.hPhase:0;
   const col=p.role.includes('lever')?(bit?'#2563EB':'#E2E8F0'):colors[p.role]??'#87998f';
   this.icon(c,model,x,y-size*.55,size,sprite,col);
   if(p.id===control)this.dot(c,x-5,y-size-5,'#FF5500');
   if(p.id===helper)this.dot(c,x+5,y-size-5,'#00C8FF');
   c.fillStyle='#253f34';c.font='bold 10px system-ui';c.textAlign='center';c.fillText(p.id,x,y+18);c.textAlign='left';
  }
  c.fillStyle='#253f34';c.font='bold 14px system-ui';c.fillText('Connected room #'+site.toLocaleString()+' · x='+String(site*this.stride)+' · '+(sprite?'VTech part models':'Colored model blocks'),18,22);
  c.font='11px system-ui';c.fillText('Same 7 sites, 5 mergers and 20 powered transport connections in both views',18,40);
  c.fillText('Conditional port routing, compressed axes · actual stock fit remains open',18,h-12);
  this.info.textContent='Room '+site+' · data '+state.bit+' · control phase '+state.cPhase+' · helper phase '+state.hPhase+(event?' · '+event.part+' · '+active.size+' routed connection(s) highlighted':' · boundary snapshot')+'. M-18 and M-09 use archived manual sprites; M-56, unnumbered lever and passive merger are source-inspired model proxies. Transport runs are compressed, not counted stock wheels.';
 }
 dot(c,x,y,col){c.fillStyle=col;c.beginPath();c.arc(x,y,5,0,Math.PI*2);c.fill();c.strokeStyle='white';c.lineWidth=1;c.stroke();}
 icon(c,id,x,y,size,sprite,col){
  const im=this.images[id];if(sprite&&im?.complete&&im.naturalWidth){const h=size,w=h*im.naturalWidth/im.naturalHeight;c.drawImage(im,x-w/2,y-h/2,w,h);return;}
  if(sprite&&id==='M56'){c.fillStyle='#eab933';c.fillRect(x-size*.45,y-size*.10,size*.9,size*.20);c.fillStyle='#b98d0f';c.fillRect(x-size*.42,y-size*.25,size*.12,size*.44);c.fillRect(x+size*.30,y-size*.25,size*.12,size*.44);return;}
  if(sprite&&id==='lever'){c.fillStyle='#8dc92f';c.fillRect(x-size*.38,y-size*.10,size*.76,size*.20);c.fillRect(x-size*.08,y-size*.32,size*.16,size*.64);c.strokeStyle=col;c.lineWidth=3;c.beginPath();c.moveTo(x-size*.35,y+size*.27);c.lineTo(x+size*.35,y+size*.27);c.stroke();return;}
  if(sprite&&id==='merge'){c.strokeStyle='#258bd6';c.lineWidth=5;c.beginPath();c.moveTo(x-size*.33,y-size*.25);c.lineTo(x,y+size*.12);c.lineTo(x+size*.33,y-size*.25);c.moveTo(x,y+size*.12);c.lineTo(x,y+size*.35);c.stroke();return;}
  // Cubes and sprites share exactly the same manifest anchors.
  c.fillStyle=col;c.fillRect(x-size*.31,y-size*.31,size*.62,size*.62);c.fillStyle='rgba(255,255,255,.4)';c.beginPath();c.moveTo(x-size*.31,y-size*.31);c.lineTo(x-size*.11,y-size*.46);c.lineTo(x+size*.51,y-size*.46);c.lineTo(x+size*.31,y-size*.31);c.closePath();c.fill();c.fillStyle='rgba(0,0,0,.16)';c.beginPath();c.moveTo(x+size*.31,y-size*.31);c.lineTo(x+size*.51,y-size*.46);c.lineTo(x+size*.51,y+size*.16);c.lineTo(x+size*.31,y+size*.31);c.closePath();c.fill();
 }
}
