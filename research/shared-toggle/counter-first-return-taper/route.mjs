import {channel} from '../../../src/components/channel.js';
import {Component} from '../../../src/component.js';
export function returnRoute(start,end,cut) {
  const R=.12, N=16, points=[[...start]], index={};
  const add=(x,y,z)=>points.push([x,y,z]);
  const [x,y,z]=start, [a,b,c]=end;
  add(x-.12,y,z);
  const turn=(cx,cz,angle,rotation,h)=>{
    for(let i=1;i<=N;i++){
      const t=angle+rotation*i/N;
      add(cx+R*Math.cos(t),h,cz+R*Math.sin(t));
    }
  };
  turn(x-.12,z-R,Math.PI/2,Math.PI/2,y);
  index.south=points.length-1;
  add(x-.24,y,z-2*R);
  turn(x-.24+R,z-2*R,Math.PI,Math.PI/2,y);
  index.east=points.length-1;
  // Eastbound rail takes the complete drop. Two heights joined by open tangents.
  const p=x-.12, q=a-R;
  add(p+.10,y,z-3*R);
  add(q-.18,b,z-3*R);
  add(q,b,z-3*R);
  index.turn=points.length-1;
  turn(q,z-2*R,-Math.PI/2,Math.PI/2,b);
  index.north=points.length-1;
  add(a,b,-.030);
  add(a,b,c);
  const geom=channel({name:'PinnedReturnRibbon',points,width:.062,wallHeight:.036,thickness:.004});
  const component=new Component({...geom,physicalSupported:true,elevation:'fall',physical(id){
    const {bodies}=geom.physical(id);
    // Use the exact continuous ribbon mesh instead of repeated seam boxes.
    // The cut keeps wall facets, removing the floor/thickness of the long graded segment only.
    return {bodies:bodies.map(({collisionShape,...body})=>{
      const vertices=body.shape.vertices.map((v,i)=>{
        const row=Math.floor(i/24);
        if(row<=index.north||i%3!==0)return v;
        const [center]=points[row], outer=Math.abs(v-center)>.032;
        return center+Math.sign(v-center)*(outer?.025:.021);
      });
      if(!cut)return {...body,shape:{...body.shape,vertices}};
      const indices=body.shape.indices.filter((_,i)=>{
        const segment=Math.floor(i/48), side=Math.floor(i/6)%8;
        return segment!==index.east+1||![0,4].includes(side);
      });
      return {...body,shape:{...body.shape,vertices,indices}};
    })};
  }});
  return {component, points,index};
}
