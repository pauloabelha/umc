import {tryCompactPlacement} from './compact-adder-placement.mjs';
import {collectorAdderBlueprint} from './collector-adder-blueprint.mjs';
import {auditStockConnections} from './stock-connector-contract.mjs';
import {writeFileSync} from 'node:fs';
const variant=Number(process.env.VARIANT??0);
const loc={b0:[24,8,36],b1:[30,6,30],b2:[36,4,24],s0:[42,8,42],s1:[48,6,48],s2:[54,4,54],s3:[60,2,60]};
for(const [id,p] of Object.entries({dm0:[6,4,25],dm1:[-10,2,13],im0:[24,4,51],im1:[36,2,65],im2:[10,4,69]})){loc[id+'-m03']=p;loc[id+'-t10']=p;}
if(variant===1){for(const [id,p] of Object.entries({dm0:[-10,4,33],dm1:[-26,2,13],im0:[22,4,77],im1:[36,2,95],im2:[-2,4,83]})){loc[id+'-m03']=p;loc[id+'-t10']=p;}}
if(variant===2){for(const [id,p] of Object.entries({dm0:[-4,6,45],dm1:[-18,4,19],im0:[20,6,77],im1:[44,4,95],im2:[-8,6,89]})){loc[id+'-m03']=p;loc[id+'-t10']=p;}}
const yaw=Object.fromEntries(['b0','b1','b2',...Object.keys(loc).filter(id=>id.includes('-'))].map(id=>[id,Math.PI]));
const o={blueprint:collectorAdderBlueprint,locations:loc,orientations:yaw,stubs:true,stubSkip:[0,1,2,3,4],bounds:[[-76,-24,-28],[96,40,116]],maxNodes:variant?180000:120000,forbidDirectLiftChain:true,snapGrid:true,sourcePattern:true,reserveJunctions:process.env.RESERVE==='1',order:process.env.ORDER==='out'?[0,1,2,3,4,9,7,6,5,8,16,14,15,10,12,11,13,17,18,19,20,21]:[0,1,2,3,4,6,5,8,7,9,10,12,11,13,14,15,16,17,18,19,20,21]};
if(process.env.ORDER==='earlyIncrement')o.order=[0,1,2,3,4,10,11,6,5,8,7,9,12,13,14,15,16,17,18,19,20,21];
if(process.env.ORDER==='earlySum')o.order=[0,1,2,3,4,10,11,12,13,14,15,16,6,5,8,7,9,17,18,19,20,21];
if(process.env.ORDER==='earlySupport')o.order=[0,1,2,3,4,8,9,10,11,6,5,7,12,13,14,15,16,17,18,19,20,21];
if(process.env.ORDER==='supportReturnsFirst')o.order=[0,1,2,3,4,9,8,10,11,6,5,7,12,13,14,15,16,17,18,19,20,21];
if(process.env.ORDER==='supportBranchFirst')o.order=[0,1,2,3,4,9,8,10,11,5,6,7,12,13,14,15,16,17,18,19,20,21];
if(process.env.ORDER==='supportCollectorFirst')o.order=[0,1,2,3,4,9,8,7,10,11,5,6,12,13,14,15,16,17,18,19,20,21];
if(process.env.ORDER==='returnFirst')o.order=[0,1,2,3,4,14,16,15,10,11,12,13,6,5,8,7,9,17,18,19,20,21];
if(process.env.ROTATE_IM0==='1'){yaw['im0-m03']=0;yaw['im0-t10']=0;}
for(const id of (process.env.ROTATE_COLLECTORS??'').split(',').filter(Boolean)){yaw[id+'-m03']=0;yaw[id+'-t10']=0;}
for(const [id,p] of Object.entries(JSON.parse(process.env.COLLECTOR_POSES??'{}'))){loc[id+'-m03']=p;loc[id+'-t10']=p;}
o.stubRecipes=JSON.parse(process.env.STUB_RECIPES??'{}');
o.stubLengths=JSON.parse(process.env.STUB_LENGTHS??'{}');
o.includeHousing=process.env.HOUSING==='1';
o.supportAware=process.env.SUPPORT==='1';if(o.supportAware)o.bounds[0][1]=-4;
o.onRoute=info=>console.error(JSON.stringify(info));
const r=tryCompactPlacement(0,0,o);
if(r.plan){
 const audit=auditStockConnections(r.assembly.manifest);
 if(audit.byStatus['requires-junction-evidence'])throw Error('Rail-rail join persists');
 writeFileSync(new URL('./'+(process.env.PLAN_OUT??'collector-source-pattern-plan.json'),import.meta.url),JSON.stringify(r.plan,null,2)+'\n');
 console.log(JSON.stringify({variant,reserveJunctions:o.reserveJunctions,status:r.status,byStatus:audit.byStatus,parts:r.assembly.manifest.parts.length,audit:r.audit},null,2));
}else console.log(JSON.stringify({variant,reserveJunctions:o.reserveJunctions,status:r.status,reason:r.reason,audit:r.audit},null,2));
