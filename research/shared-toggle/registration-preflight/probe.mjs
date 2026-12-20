import { ferry } from './src/components/ferry.js';
const tabs=[[3,0],[-2,1]], hPin=1,hHole=1.2, travel=.4;
const rotate=([x,z],q)=>[[x,z],[-z,x],[-x,-z],[z,-x]][q];
const fits=(q,slack)=>tabs.every(p=>tabs.some(h=>rotate(p,q).every((v,i)=>Math.abs(v-h[i])<=hHole-hPin+slack+1e-10)));
const bodies=ferry().physical('test');
const fixed=bodies.bodies.filter(b=>b.motion==='fixed').map(b=>b.id);
const interfaces=bodies.bodies.filter(b=>/(key|socket|base|mount|datum|rail)/.test(b.id)).map(b=>b.id);
const modeledDatum=bodies.visuals.filter(v=>v.kind==='motor-base').length;
function restraint(seat,upstream,downstream){return seat&&upstream&&downstream;}
const report={orientations:[0,1,2,3].map(q=>({degrees:q*90,passesRelaxedNecessaryTest:fits(q,q===0?0:travel)})),definitions:{fixed,interfaces,visualMotorBase:modeledDatum},commonDatum:{allThreeInterfacesRequired:true,actualPinnedGeometry:restraint(true,interfaces.length>0,interfaces.length>0),disengagedThird:restraint(true,false,true),disengagedFourth:restraint(true,true,false)}};
if(!report.orientations[0].passesRelaxedNecessaryTest||report.orientations.slice(1).some(r=>r.passesRelaxedNecessaryTest)||report.commonDatum.actualPinnedGeometry)throw Error('Falsified pinned preflight assumptions');
console.log(JSON.stringify(report,null,2));
