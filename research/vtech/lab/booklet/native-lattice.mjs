// Logical 3-D native component diagram, not stock geometry. Each node and
// edge is directly indexed by the room template and the flat UMC wiring.
import {elaborateRoom} from '../../papers/umc-course/engine/room-topology.mjs';
const template=elaborateRoom();
const anchors={L:[0,0,0],S:[6,0,0],B:[2,0,2],X:[3,0,4],C:[1,0,6],H:[4,0,6],D:[6,0,8],S0:[4,0,10],S1:[7,0,10],'0':[3,0,13],'1':[7,0,13],Lexit:[0,0,10],merge0:[0,0,3],merge1:[0,0,7],merge2:[2,0,0],merge3:[4,0,0],merge4:[7,0,4]};
const portId=(site,id)=>site+'/'+id;
export function nativeLattice(net){
 const nodes=[],links=[],byId=new Map();
 for(let site=0;site<net.initial.length;site++)for(const p of template.pieces){
  const point=anchors[p.id];if(!point)throw Error('Unknown native part');const id=portId(site,p.id),node={id,site,local:p.id,role:p.role,point:[point[0]+site*12,point[1],point[2]]};
  nodes.push(node);byId.set(id,node);
 }
 for(let site=0;site<net.initial.length;site++)for(const r of template.routes)links.push({from:portId(site,r.from.split('.')[0]),to:portId(site,r.to.split('.')[0]),site,route:r.id,local:true});
 const terminal=new Map();
 for(const [i,dst] of net.wire.entries()){
  const site=Math.floor(i/3),out=i%3,from=portId(site,['0','1','Lexit'][out]);let to;
  if(dst>=0)to=portId(dst>>1,dst&1?'L':'S');
  else{
   if(!terminal.has(dst)){
    to='terminal/'+dst;const node={id:to,site:null,local:String(dst),role:'boundary exit',point:[(net.initial.length-1)*6+terminal.size*3,0,17]};terminal.set(dst,to);nodes.push(node);byId.set(to,node);
   }to=terminal.get(dst);
  }
  links.push({from,to,site,out,local:false});
 }
 if(links.some(e=>!byId.has(e.from)||!byId.has(e.to)))throw Error('Dangling logical wire');
 return {nodes,links,byId};
}
