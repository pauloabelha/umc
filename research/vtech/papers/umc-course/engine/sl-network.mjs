// Shared ideal S/L network construction; paired switches and entry duplication
// follow the repository q2 compiler (Ani et al.).
export class Builder {
 bits=[]; names=[]; wires=[]; 
 part(name,bit=0){const i=this.bits.length;this.bits.push(bit);this.names.push(name);this.wires.push([-1,-1,-1]);return i;}
 // Input encoding: 2*site + (0:S, 1:L); output 0,1 old bit, 2 straight L.
 connect([site,out],dst){if(this.wires[site][out]!==-1)throw Error('Already wired');this.wires[site][out]=dst;}
 pair(name,bit){const a=this.part(name+'.A',bit),b=this.part(name+'.B',bit);
  this.connect([a,2],2*b);this.connect([b,2],2*a);
  return [{input:2*b+1,outputs:[[a,0],[a,1]]},{input:2*a+1,outputs:[[b,0],[b,1]]}];}
 link(p,dst){for(const o of p.outputs)this.connect(o,dst);}
 duplicate(name,p){const [u,l]=this.pair(name,1);this.link(p,u.input);
  this.connect(u.outputs[1],l.input);this.connect(l.outputs[1],p.input);
  return [{input:p.input,outputs:[l.outputs[0]]},{input:l.input,outputs:[u.outputs[0]]}];}
 reader(name,writes=1){const [read,blind]=this.pair(name,0);let a=[blind];
  while(a.length<2+writes)a.push(...this.duplicate(name+'.return',a.shift()));
  return {read,restore:a.slice(0,2),write:a[2],writes:a.slice(2),bitSite:Math.floor(read.outputs[0][0])};}
}

// Single local execution rule. Only the addressed bit changes.
export function crossSL(wire,bits,cursor){
 const site=cursor>>1,line=cursor&1,old=bits[site],out=line?2:old;
 bits[site]=1-old;return {site,entrance:line?'L':'S',old,out,next:wire[site*3+out],bit:bits[site]};
}
