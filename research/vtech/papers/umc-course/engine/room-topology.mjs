// Source of truth for the static refinement of OneBarrelNet.roomTick.
// Each external inlet/outlet and internal directed path is explicit.
// Conditional component contracts are not stock geometry qualification.
export const roomParts=Object.freeze([
 {id:'B',role:'barrel',stock:'M-18',inputs:['in'],outputs:['out']},
 {id:'X',role:'sorter',stock:'M-56',inputs:['in'],outputs:['control','helper']},
 {id:'C',role:'phase lever',stock:null,inputs:['in'],outputs:['return','exit']},
 {id:'H',role:'phase lever',stock:null,inputs:['in'],outputs:['data','return']},
 {id:'D',role:'data lever',stock:null,inputs:['in'],outputs:['left','right']},
 {id:'S0',role:'sorter',stock:'M-56',inputs:['in'],outputs:['control','helper']},
 {id:'S1',role:'sorter',stock:'M-56',inputs:['in'],outputs:['control','helper']}
].map(Object.freeze));
const edge=(a,b)=>({from:a,to:b});
export const roomEdges=Object.freeze([
 edge('L.out','B.in'),edge('S.out','D.in'),edge('B.out','X.in'),
 edge('X.control','C.in'),edge('X.helper','H.in'),
 edge('C.return','B.in'),edge('C.exit','Lexit.in'),
 edge('H.data','D.in'),edge('H.return','B.in'),
 edge('D.left','S0.in'),edge('D.right','S1.in'),
 edge('S0.control','0.in'),edge('S0.helper','B.in'),
 edge('S1.control','1.in'),edge('S1.helper','B.in')
].map(Object.freeze));
export const canonicalRoomPosition=(p,who)=>({barrel:'B',sorter:'X',phase:who==='control'?'C':'H',mouth:'D',arm0:'S0',arm1:'S1',out0:'0',out1:'1',out2:'Lexit'})[p];
// Desugar fan-in explicitly; no incoming rail shares a socket.
export function elaborateRoom(){
 const modules=[...roomParts,{id:'L',role:'boundary inlet',inputs:['external'],outputs:['out']},{id:'S',role:'boundary inlet',inputs:['external'],outputs:['out']},...['0','1','Lexit'].map(id=>({id,role:'boundary exit',inputs:['in'],outputs:['external']}))];
 const groups=new Map(),links=[],byOutput=new Map();
 for(const {from,to} of roomEdges){if(!groups.has(to))groups.set(to,[]);groups.get(to).push(from);}
 let counter=0;
 function link(from,to){const id=links.length;links.push({id,from,to});byOutput.set(from,id);}
 for(const [to,initial] of groups){let q=initial.slice();while(q.length>1){const next=[];for(let i=0;i<q.length;i+=2){if(i+1===q.length){next.push(q[i]);continue;}const id='merge'+counter++;modules.push({id,role:'merge',stock:null,inputs:['left','right'],outputs:['out']});link(q[i],id+'.left');link(q[i+1],id+'.right');next.push(id+'.out');}q=next;}link(q[0],to);}
 const chains=new Map();
 for(const {from,to} of roomEdges){let at=from;const path=[];for(let i=0;i<modules.length;i++){const l=links[byOutput.get(at)];if(!l)throw Error('Missing room wire');path.push(l.id);if(l.to===to){chains.set(from,path);break;}const id=l.to.split('.')[0];if(!id.startsWith('merge'))throw Error('Wrong room destination');at=id+'.out';}if(!chains.has(from))throw Error('Merge cycle');}
 // All ports are separate integer sockets on the datum plane. The layout
 // is a candidate transport partition, not claimed stock fit. Each edge
 // owns a powered-up shaft and a disjoint positive-z depth lane.
 const ports=new Map(),pieces=[];let x=0;
 for(const m of modules){const base=x;for(const name of [...m.inputs,...m.outputs]){ports.set(m.id+'.'+name,[x,0,0]);x+=4;}pieces.push({...m,anchor:[base+Math.max(0,m.inputs.length+m.outputs.length-1)*2,0,0]});x+=4;}
 const depth=4*links.length,maxSpan=Math.max(...links.map(e=>Math.abs(ports.get(e.from)[0]-ports.get(e.to)[0]))),H=2*depth+maxSpan+8;
 const routes=links.map(l=>{const a=ports.get(l.from)[0],b=ports.get(l.to)[0],z=4*(l.id+1),high=H-z,mid=high-1,end=mid-Math.abs(a-b),low=z+4;
 const points=[[a,0,0],[a,H,0],[a,high,z],[a,mid,z],[b,end,z],[b,low,z],[b,4,0],[b,0,0]];
 const kinds=['powered-up','descending-ramp','gravity-down','descending-ramp','gravity-down','descending-ramp','gravity-down'];
 return {...l,segments:kinds.map((kind,i)=>({kind,from:points[i],to:points[i+1]}))};});
 return {pieces,ports,routes,chains,bounds:[x,H+1,depth+1],stockFit:false};
}
export function nativeEventPath(layout,e){
 const moves=e.who==='both'?['control','helper']:[e.who],found=[];
 for(const who of moves){const a=canonicalRoomPosition(e.before[who],who),b=canonicalRoomPosition(e.room[who],who);const link=roomEdges.find(l=>l.from.split('.')[0]===a&&l.to.split('.')[0]===b);if(!link)throw Error('Native event lacks static path '+a+' → '+b);if(!found.includes(link.from))found.push(link.from);}
 return found.flatMap(id=>layout.chains.get(id));
}
