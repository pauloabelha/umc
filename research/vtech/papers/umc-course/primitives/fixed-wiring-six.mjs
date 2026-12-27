// Literal table on p.54, Fixed-Wiring edition. AU AV BU BV RU RV.
// Each row is Branch new pose 0, Branch new pose 1, then Blind.
// Native q is the complement of the pose; q before a flip selects new pose.
export const names=Object.freeze(['A.U','A.V','B.U','B.V','R.U','R.V']);
export const entries=Object.freeze({inc:3,decjz:1});
export const exits=Object.freeze({inc:-2,overflow:-3,zero:-4,dec:-5});
export const wiring=Object.freeze([7,-2,2, -5,5,0, 9,-2,6, -5,11,4, -3,3,10, -4,11,8]);
export function initial(value,operation){
 if(!Number.isInteger(value)||value<0||value>3||!Object.hasOwn(entries,operation))throw Error('Invalid request');
 return {wire:Int32Array.from(wiring),initial:Uint8Array.of(1-(value&1),1-(value&1),1-(value>>1),1-(value>>1),1,1),entry:entries[operation],terminalCount:4};
}
export function decode(q){
 if(q.length!==6||q[0]!==q[1]||q[2]!==q[3]||q[4]!==1||q[5]!==1)throw Error('Not a ready six-switch boundary');
 return (1-q[0])+2*(1-q[2]);
}
export function expected(value,operation){
 return operation==='inc'?{value:(value+1)%4,exit:value===3?exits.overflow:exits.inc}:{value:Math.max(value-1,0),exit:value===0?exits.zero:exits.dec};
}
