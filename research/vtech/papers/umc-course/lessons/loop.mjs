import {bits,pairs,nums,ar} from './shared.mjs';
export default {id:'loop',arch:ar(8,16),inputs:nums.map(n=>[n]),source:([n])=>`u4 laps = ${n};\nbit x = 0;\nwhile(laps != 0) {\n  flip(x);\n  laps--;\n}\nhalt();`,expected:([n])=>(n%2)*16,example:[3]};
