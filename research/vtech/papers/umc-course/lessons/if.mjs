import {bits,pairs,nums,ar} from './shared.mjs';
export default {id:'if',arch:ar(4,8),inputs:bits.map(a=>[a]),source:([a])=>`bit a = ${a};\nbit left = 0;\nbit right = 0;\nif(a) { flip(right); }\nelse { flip(left); }\nhalt();`,expected:([a])=>a?5:2,example:[1]};
