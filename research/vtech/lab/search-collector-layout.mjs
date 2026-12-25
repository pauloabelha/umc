import {tryCompactPlacement} from './compact-adder-placement.mjs';
import {writeFileSync} from 'node:fs';
import {collectorAdderBlueprint} from './collector-adder-blueprint.mjs';
const loc={
 b0:[24,8,36],b1:[30,6,30],b2:[36,4,24],
 s0:[42,8,42],s1:[48,6,48],s2:[54,4,54],s3:[60,2,60],
};
for(const [id,p] of Object.entries({dm0:[6,4,25],dm1:[-10,2,13],im0:[24,4,51],im1:[36,2,65],im2:[10,4,69]})){
 loc[id+'-m03']=p;loc[id+'-t10']=p;
}
const yaw=Object.fromEntries(['b0','b1','b2',...Object.keys(loc).filter(id=>id.includes('-'))].map(id=>[id,Math.PI]));
const o={blueprint:collectorAdderBlueprint,locations:loc,orientations:yaw,stubs:true,stubSkip:[0,1,2,3,4],bounds:[[-60,-24,-28],[90,34,100]],maxNodes:160000,forbidDirectLiftChain:true,snapGrid:true};
const r=tryCompactPlacement(0,0,o);
if(r.plan){writeFileSync(new URL("./collector-adder-plan.json",import.meta.url),JSON.stringify(r.plan,null,2)+"\n");}
console.log(JSON.stringify({status:r.status,reason:r.reason,audit:r.audit,parts:r.assembly?.manifest.parts.length},null,2));
