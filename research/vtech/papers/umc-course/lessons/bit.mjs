import {bits,pairs,nums,ar} from './shared.mjs';
export default {id:'bit',arch:ar(2,2),inputs:bits.map(x=>[x]),source:([x])=>`bit x = ${x};\nbit frame = 1;\nflip(x);\nhalt();`,expected:([x])=>3-x,example:[0]};
