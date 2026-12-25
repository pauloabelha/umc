// Offline bounded diagnostic search. Not a stock design or a viewer release.
import {tryCompactPlacement} from './compact-adder-placement.mjs';
import {wideReceiverModel} from './wide-receiver-model.mjs';
const loc={
 b0:[24,8,36],b1:[30,6,30],b2:[36,4,24],
 dm0:[6,4,24],dm1:[-10,4,12],
 s0:[42,8,42],s1:[48,6,48],s2:[54,4,54],s3:[60,2,60],
 im0:[24,4,50],im1:[36,0,64],im2:[10,4,68],
};
const yaw=Object.fromEntries(['b0','b1','b2','dm0','dm1','im0','im1','im2'].map(id=>[id,Math.PI]));
const o={receiver:wideReceiverModel,locations:loc,orientations:yaw,stubs:true,stubSkip:[0,1,2,3,4],bounds:[[-60,-24,-28],[90,34,100]],maxNodes:160000};
const r=tryCompactPlacement(0,0,o);
console.log(JSON.stringify({status:r.status,reason:r.reason,audit:r.audit,parts:r.assembly?.manifest.parts.length},null,2));
