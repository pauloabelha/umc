// Source-anchored approximate model of the actual two-piece collector stack
// M-03 above T-10, Adventure S100 guide PDF p4, step 1-6.
// Dimensions inferred from lattice proportions, NOT measured. Two opposite
// rail approaches are a proposed gravity capture contract: the manufacturer
// picture documents the vertical stack and one exiting track, NOT dual input
// connectors. Neither physical capture nor stock connector fit is certified.
import {Component} from '../../../src/component.js';
import {channel} from '../../../src/components/channel.js';
const source='VTech 5036 Adventure Set S100 Guide de Construction, PDF p4, printed p06, step 1-6; M-03 / T-10 inventory PDF p2';
const hport=(direction,position,normal)=>({direction,position,normal,up:[0,1,0]});
const vport=(direction,position,normal)=>({direction,position,normal,up:[0,0,1]});
const pass=(inputs)=>({input,marble})=>{if(!inputs.includes(input)||!marble?.id)throw Error('Invalid collector input');return {output:'out',marble:structuredClone(marble)};};
export function m03CollectorModel({throat}={}){
 const R=.06,inner=.023,ports={left:hport('input',[-R,.06,0],[-1,0,0]),right:hport('input',[R,.06,0],[1,0,0]),out:vport('output',[0,0,0],[0,-1,0])};
 return new Component({name:'M03 Collector — estimated model',expectedDuration:1,elevation:'fall',ports,
  evidence:{status:'approximate-stock-inspired-unqualified',source,scope:'Octagonal bowl with central aperture. Opposite horizontal entry at lip is a proposed drop handoff, not verified stock snap or dual-input behavior.',dimensions:{diameter:2*R,aperture:2*inner,drop:.06}},
  semantic:pass(['left','right']),
  physical(id){
   // Four connected octagonal rings (rim, inward slope, lower neck and
   // outer underside). This is a finite bowl shell with an open aperture.
   const rings=[[R,.06],[R-.006,.05],[inner,.005],[inner,0],[inner+.005,0],[inner+.005,.003],[R,.045],[R+.005,.06]];
   // A passive lip at the exhausted merge above a rocking tray. Preserve
   // the entry, major axis and socket datum. Narrow only the transverse
   // direction over the last 10 mm. Optional, unmeasured fixture geometry.
   if(throat?.bore!==undefined){
    // Alternative straight outlet around both axes. Ten millimetres of
    // straight neck after the conical bed, with at least a 1.2 mm
    // radial allowance on each side of a 21.6 mm sphere.
    const r=throat.bore;
    if(!(r>=.013 && r<=.016))throw Error('Outside the M03 bore range');
    rings.splice(2,4,[r,.005],[r,-.005],[r+.004,-.005],[r+.004,.003]);
   }else if(throat!==undefined){
    if(!(throat>=.015 && throat<=.021))throw Error('Outside the M03 neck range');
    rings.splice(3,1,[inner,-.005,throat],[inner+.003,-.005,throat+.003]);
   }
   const vertices=[],indices=[],n=8;
   for(const [r,y,z=r] of rings)for(let j=0;j<n;j++){
    const a=(j+.5)*2*Math.PI/n;vertices.push(r*Math.cos(a),y,z*Math.sin(a));
   }
   for(let i=0;i<rings.length;i++)for(let j=0;j<n;j++){
    const a=i*n+j,b=i*n+(j+1)%n,c=((i+1)%rings.length)*n+j,d=((i+1)%rings.length)*n+(j+1)%n;
    indices.push(a,b,c,b,d,c);
   }
   return {bodies:[{id:id+'/octagonal-bowl',motion:'fixed',position:[0,0,0],rotation:[0,0,0,1],shape:{kind:'trimesh',vertices,indices},color:'#8dc92f',friction:.2,restitution:0}]};
  }});
}
export function t10SpiralModel(){
 const r=.06,points=[[0,0,0],[r/2,-.012,0],[r,-.024,0]],n=48;
 // One descending spiral to the side outlet; modeled, no hidden graph jump.
 for(let i=1;i<=n;i++){const a=-1.5*Math.PI*i/n;points.push([r*Math.cos(a),-.024-.096*i/n,r*Math.sin(a)]);}
 points.push([.06,-.12,.06]);
 const model=channel({name:'Ramp',color:'#2863bb',points,width:.04,wallHeight:.035,thickness:.004,source,scope:'Blue descending T10 spiral inferred from stock illustration; pitch and connector geometry unmeasured'});
 return new Component({...model,name:'T10 Spiral — estimated model',elevation:'fall',
  ports:{in:vport('input',[0,0,0],[0,1,0]),out:hport('output',[.06,-.12,.06],[1,0,0])},
  evidence:{status:'approximate-stock-inspired-unqualified',source,scope:'Vertical M03 attachment and side exit documented; approximate internal spiral path and outlet pitch not measured.',path:points},
  semantic:pass(['in'])});
}
