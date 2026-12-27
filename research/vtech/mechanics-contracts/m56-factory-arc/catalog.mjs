/** All dimensions are inferred CELLS, never physical VTech measurements.
 * source: VTech 5716 pp2-3,21 and 5296 pp4-6. Shared shape recipes for visual and collisions.
 */
export const colors={blue:'#149bd4',orange:'#d88a29',red:'#ed243b',green:'#8dc92f',yellow:'#f3c22b',gray:'#a9adb0',base:'#e8e7df',baseDark:'#616669',dark:'#34414e'};
export const STOCK={
 'B-01':{name:'Straight support',color:'blue',size:[1,1,1],ports:[['in',[0,1,.5]],['out',[1,1,.5]]],source:'5716 p2'},
 'B-02':{name:'Orange support',color:'orange',size:[1,1,1],ports:[['in',[0,1,.5]],['out',[1,1,.5]]],source:'5716 p2'},
 'B-03':{name:'Open support',color:'gray',size:[1,1,1],ports:[['in',[0,1,.5]],['out',[1,1,.5]]],source:'5716 p2'},
 'B-05':{name:'Corner support',color:'red',size:[1,1,1],ports:[['in',[0,1,.5]],['out',[.5,1,1]]],source:'5716 p2'},
 'P-01':{name:'Grid base',color:'base',size:[4,1,2],ports:[],source:'5716 p2'},
 'T-04':{name:'Lime curved track',color:'green',size:[2,1,2],ports:[['in',[0,1,.5]],['out',[1.5,1,2]]],source:'5716 p21'},
 'T-06':{name:'Straight track',color:'gray',size:[2,1,1],ports:[['in',[0,1,.5]],['out',[2,1,.5]]],source:'5716 p2'},
 'T-08':{name:'Down ramp',color:'red',size:[2,2,1],ports:[['in',[0,2,.5]],['out',[2,1,.5]]],source:'5296 p5'},
 'T-14':{name:'Curved inlet',color:'yellow',size:[2,2,1],ports:[['in',[0,2,.5]],['out',[2,1,.5]]],source:'5296 p2'},
 'T-17':{name:'Curved catch',color:'gray',size:[2,2,2],ports:[['in',[0,2,.5]],['out',[2,1,1.5]]],source:'5716 p21'},
 'M-18':{name:'Flip & tilt barrel',color:'green',size:[3,2,2],ports:[['in',[0,2,.5]],['out',[3,0,.5]]],source:'5296 p4'},
 'M-56':{name:'Magnetic zipline',color:'yellow',size:[4,2,1],ports:[['in',[0,2,.5]],['out',[4,1,.5]],['drop',[1,0,.5]]],source:'5716 pp3,21'},
};
export const PITCH=.04, RADIUS=14*3/154, GRAVITY=9.81;
export const box=(id,p,size,color,rot=0,physical=true)=>({id,kind:'box',p,size,color,rot,physical});
/** Segmented U channel from 3D centerline; walls and floor are the actual shape boxes. */
export function channel(id,points,{width=.67,wall=.18,thick=.07,color='gray'}={}){
 const shapes=[];for(let i=0;i<points.length-1;i++){
  const a=points[i],b=points[i+1],d=b.map((v,j)=>v-a[j]);const L=Math.hypot(...d);if(L<.001) continue;
  const p=a.map((v,j)=>(v+b[j])/2),horizontal=Math.hypot(d[0],d[2]),yaw=Math.atan2(-d[2],d[0]),roll=Math.atan2(d[1],horizontal);
  const normal=[-Math.sin(yaw),0,-Math.cos(yaw)];
  const base={kind:'box',rotation:[yaw,roll],color,physical:true};
  shapes.push({...base,id:`${id}/floor${i}`,p:[p[0],p[1]-thick/2,p[2]],size:[L+.025,thick,width]});
  for(const sign of [-1,1])shapes.push({...base,id:`${id}/wall${i}/${sign}`,p:[p[0]+normal[0]*sign*width/2,p[1]+wall/2,p[2]+normal[2]*sign*width/2],size:[L+.025,wall,.075]});
 }
 return shapes;
}
export function validatePorts(connections,tol=1e-9){return connections.map(c=>({id:c.id,offset:Math.hypot(...c.a.map((v,i)=>v-c.b[i])),ok:Math.hypot(...c.a.map((v,i)=>v-c.b[i]))<=tol}));}
