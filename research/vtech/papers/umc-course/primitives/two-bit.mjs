// Minimal direct UMC components, not optimized compiler output.
// State convention: pose=0(left), pose=1(right); the inherited S/L
// engine stores q=1-pose (next arm). Branch output is the NEW pose.
// Every bit's storage belongs to one shared switch. No state reset.
export const ENTER_A=0, ENTER_B=2, BLIND_A=1, BLIND_B=3;
export const NORMAL=-2,ZERO_OR_WRAP=-3,UNUSED=-4;
export const toNative=n=>Uint8Array.from([1-(n&1),1-((n>>1)&1)]);
export const fromNative=q=>(1-q[0])+2*(1-q[1]);
export const circuits=Object.freeze({
  counter:Object.freeze({title:'Modulo-four counter',wire:[ENTER_B,ENTER_A,UNUSED,ENTER_A,ENTER_A,UNUSED],loop:true}),
  inc:Object.freeze({title:'INC',wire:[ENTER_B,NORMAL,UNUSED,ZERO_OR_WRAP,NORMAL,UNUSED]}),
  dec:Object.freeze({title:'DEC',wire:[NORMAL,ENTER_B,UNUSED,NORMAL,ZERO_OR_WRAP,UNUSED]}),
  decjz:Object.freeze({title:'DECJZ',wire:[NORMAL,ENTER_B,BLIND_B,NORMAL,BLIND_A,ZERO_OR_WRAP]})
});
export function initial(circuit,n){
 if(!Object.hasOwn(circuits,circuit)||!Number.isInteger(n)||n<0||n>3)throw Error('Invalid circuit / state');
 return {wire:Int32Array.from(circuits[circuit].wire),initial:toNative(n),entry:ENTER_A,terminalCount:3};
}
export function expected(circuit,n){
 switch(circuit){
 case 'counter':return {value:(n+1)%4,exit:ENTER_A};
 case 'inc':return {value:(n+1)%4,exit:n===3?ZERO_OR_WRAP:NORMAL};
 case 'dec':return {value:(n+3)%4,exit:n===0?ZERO_OR_WRAP:NORMAL};
 case 'decjz':return {value:n===0?0:n-1,exit:n===0?ZERO_OR_WRAP:NORMAL};
 default:throw Error('Invalid circuit');
 }
}
