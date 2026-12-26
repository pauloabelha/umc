import {bits,pairs,nums,ar} from './shared.mjs';
export default {id:'adder',arch:ar(8,16),inputs:nums.flatMap(a=>nums.map(b=>[a,b])),source:([a,b])=>`u4 a = ${a};\nu4 b = ${b};\nwhile (b != 0) {\n  b--;\n  a++;\n}\nhalt();`,expected:([a,b])=>a+b,example:[2,3]};
