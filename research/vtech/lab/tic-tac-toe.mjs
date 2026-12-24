// Finite interactive game compiled into the ideal S/L switch vocabulary.
// Architecture derived from research/shared-toggle/q2-compiler/q2.py
// (Ani et al. paired switches and entry duplication). No game rule is evaluated
// by the runtime. Only the external inlet, retained bits and static wires.
class Builder {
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
 reader(name){const [read,blind]=this.pair(name,0);let a=[blind];
  while(a.length<3)a.push(...this.duplicate(name+'.return',a.shift()));
  return {read,restore:a.slice(0,2),write:a[2],bitSite:Math.floor(read.outputs[0][0])};}
}
// Negative destinations are exits. -1 is never a legal destination.
export const EXIT=Object.freeze({WAIT:-2,INVALID:-3,X:-4,O:-5,DRAW:-6});
const LINES=[[0,1,2],[3,4,5],[6,7,8],[0,3,6],[1,4,7],[2,5,8],[0,4,8],[2,4,6]];
export function compileGame(){
 const ir=[], calls=new Map(), writes=new Map();
 const read=(bit,zero,one)=>{const id=ir.length;ir.push({bit,zero,one});if(!calls.has(bit))calls.set(bit,[]);calls.get(bit).push(id);return id;};
 const flip=(bit,next)=>{if(writes.has(bit))throw Error('Multiple write callers require explicit caller return');const id=ir.length;ir.push({bit,next});writes.set(bit,id);return id;};
 const nextTurn=flip('turn',EXIT.WAIT);
 let full=EXIT.DRAW;
 for(let i=8;i>=0;i--)full=read('X'+i,read('O'+i,nextTurn,full),full);
 const win=(player)=>{let next=full;for(const line of [...LINES].reverse()){let yes=EXIT[player];for(const square of [...line].reverse())yes=read(player+square,next,yes);next=yes;}return next;};
 const x=win('X'),o=win('O');
 const selectors=Array.from({length:9},(_,i)=>read('X'+i,read('O'+i,read('turn',flip('X'+i,x),flip('O'+i,o)),EXIT.INVALID),EXIT.INVALID));
 const builder=new Builder(),entries=[],copies={};
 for(const [bit,ids] of calls){
  copies[bit]=ids.map((id,index)=>{const r=builder.reader(bit+'.reader'+index);entries[id]=r.read.input;return {...r,id};});
  entries[writes.get(bit)]=copies[bit][0].write.input;
 }
 const dest=d=>d<0?d:entries[d];
 for(const [bit,rs] of Object.entries(copies)){
  for(let j=0;j<rs.length;j++){
   const r=rs[j],n=ir[r.id];
   builder.connect(r.read.outputs[0],r.restore[0].input);builder.connect(r.read.outputs[1],r.restore[1].input);
   builder.link(r.restore[0],dest(n.zero));builder.link(r.restore[1],dest(n.one));
   builder.link(r.write,j+1<rs.length?rs[j+1].write.input:dest(ir[writes.get(bit)].next));
  }
 }
 if(builder.wires.some(row=>row.includes(-1)))throw Error('Unwired output');
 return Object.freeze({initial:Uint8Array.from(builder.bits),wire:Int32Array.from(builder.wires.flat()),names:Object.freeze(builder.names),entries:Object.freeze(selectors.map(dest)),copies:Object.freeze(Object.fromEntries(Object.entries(copies).map(([bit,rs])=>[bit,Object.freeze(rs.map(r=>r.bitSite))])))});
}
export class MarbleGame {
 constructor(circuit=compileGame(),state=null){this.circuit=circuit;this.bits=state?Uint8Array.from(state):circuit.initial.slice();this.cursor=null;this.visits=0;this.exit=null;}
 // Human selects an entrance. No inspection or mutation of game state occurs.
 choose(square){if(this.cursor!==null||![null,EXIT.WAIT,EXIT.INVALID].includes(this.exit)||!Number.isInteger(square)||square<0||square>=9)throw Error('Input unavailable');this.cursor=this.circuit.entries[square];this.exit=null;}
 step(){if(this.cursor===null)return null;
  const site=this.cursor>>1,line=this.cursor&1,old=this.bits[site];this.bits[site]=1-old;
  const output=line?2:old,next=this.circuit.wire[site*3+output];this.visits++;
  if(next<0){this.exit=next;this.cursor=null;}else this.cursor=next;
  return {site,entrance:line?'L':'S',old,output,next,bit:this.bits[site]};
 }
 run(square){this.choose(square);let step=0;while(this.cursor!==null&&step++<100000)this.step();if(this.cursor!==null)throw Error('No first exit');return this.exit;}
 // Read-only display at a completed-call boundary.
 observe(){if(this.cursor!==null)throw Error('State is not stable during traversal');let val=bit=>this.bits[this.circuit.copies[bit][0]];
  return {board:Array.from({length:9},(_,i)=>val('X'+i)?'X':val('O'+i)?'O':''),turn:val('turn')?'O':'X',exit:this.exit};}
}
