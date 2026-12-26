import {bits,pairs,nums,ar} from './shared.mjs';
export default {id:'decjz',arch:ar(8,16),inputs:Array.from({length:16},(_,i)=>[i]),source:([n])=>`u4 n = ${n};\nbit z = 0;\nif (n == 0) {\n  flip(z);\n} else {\n  n--;\n}\nhalt();`,expected:([n])=>n===0?16:n-1,example:[0]};
