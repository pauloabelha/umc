// Observer only: records completed component events. No state mutations,
// no inferred transitions, and no fabricated Marbly instructions.
export class CollectorTrace {
 #records=[];
 get length(){return this.#records.length;}
 append(event){
  const e=structuredClone(event);
  let boundary=null;
  if(/^b[0-2]$/.test(e.component)&&e.output==='right')boundary='DEC complete';
  else if(/^s[0-3]$/.test(e.component)&&e.output==='left')boundary='INC complete';
  else if(e.halted&&e.component==='b2'&&e.output==='left')boundary='DEC underflow / HALT';
  else if(e.halted&&e.component==='s3'&&e.output==='right')boundary='INC overflow / FAULT';
  const record={...e,visit:this.length+1,boundary};
  this.#records.push(record);
  return structuredClone(record);
 }
 tail(count=40,boundaryOnly=false){
  const records=boundaryOnly?this.#records.filter(r=>r.boundary):this.#records;
  return structuredClone(records.slice(-count).reverse());
 }
 snapshot(){return structuredClone(this.#records);}
}
