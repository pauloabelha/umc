import {bits,pairs,nums,ar} from './shared.mjs';
export default {id:'inc',arch:ar(4,8),inputs:Array.from({length:16},(_,i)=>[i]),source:([n])=>`u4 n = ${n};\nn++;\nhalt();`,expected:([n])=>(n+1)%16,example:[3]};
