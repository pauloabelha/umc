import {bits,pairs,nums,ar} from './shared.mjs';
export default {id:'jump',arch:ar(2,4),inputs:bits.map(x=>[x]),assembly:'I0: JMP I2\nI1: TGL 0, I3, I3\nI2: JMP I3\nI3: HALT',expected:([x])=>x,example:[1]};
