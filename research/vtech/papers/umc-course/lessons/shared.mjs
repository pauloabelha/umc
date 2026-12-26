export const bits=[0,1], pairs=bits.flatMap(a=>bits.map(b=>[a,b])), nums=Array.from({length:4},(_,i)=>i), ar=(dataBits,slots)=>({dataBits,slots});
