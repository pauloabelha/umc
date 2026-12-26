// FUN paired-switch construction. One fixed graph, both public entries.
// Each digit stores two physical pose copies P,M. Equality holds at call boundaries.
export const names=Object.freeze(['A.P','A.M','B.P','B.M']);
export const entries=Object.freeze({inc:3,dec:1});
export const exits=Object.freeze({inc:-2,overflow:-3,underflow:-4,dec:-5});
// Each row: Branch new pose 0, Branch new pose 1, fixed Blind outlet.
export const wiring=Object.freeze([7,-2,2, -5,5,0, -3,-2,6, -5,-4,4]);
export function initial(value,operation){
 if(!Number.isInteger(value)||value<0||value>3||!Object.hasOwn(entries,operation))throw Error('Invalid request');
 return {wire:Int32Array.from(wiring),initial:Uint8Array.from([1-(value&1),1-(value&1),1-(value>>1),1-(value>>1)]),entry:entries[operation],terminalCount:4};
}
export function decode(q){
 if(q.length!==4||q[0]!==q[1]||q[2]!==q[3])throw Error('Not a paired memory boundary');
 return (1-q[0])+2*(1-q[2]);
}
export function expected(value,operation){
 return operation==='inc'?{value:(value+1)%4,exit:value===3?exits.overflow:exits.inc}:{value:(value+3)%4,exit:value===0?exits.underflow:exits.dec};
}
