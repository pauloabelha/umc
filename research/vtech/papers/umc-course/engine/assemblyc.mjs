// AssemblyC 0.1: fixed bit-CPU word format, label resolution and ROM encoding.
export const OP=Object.freeze({HALT:0,JMP:1,TEST:2,TGL:3});
export function assemble(cpu,source){
 const labels=new Map(),lines=[];
 for(const raw of source.split('\n')){
  let s=raw.replace(/;.*/,'').trim();if(!s)continue;
  const label=s.match(/^([A-Za-z_]\w*):\s*(.*)$/);if(label){if(labels.has(label[1]))throw Error('Duplicate label');labels.set(label[1],lines.length);s=label[2];}
  if(s)lines.push(s.split(/[\s,]+/));
 }
 if(lines.length>cpu.slots)throw Error('Program exceeds ROM');
 const val=(x,max)=>{const n=labels.has(x)?labels.get(x):/^\d+$/.test(x??'')?Number(x):NaN;if(!Number.isInteger(n)||n<0||n>=max)throw Error('Invalid operand '+x);return n;};
 const program=lines.map(([mn,...args])=>{if(!Object.hasOwn(OP,mn))throw Error('Unknown opcode '+mn);if(mn==='HALT'){if(args.length)throw Error('HALT takes no operands');return {op:OP.HALT,addr:0,lo:0,hi:0};}if(mn==='JMP'){if(args.length!==1)throw Error('JMP takes one operand');return {op:OP.JMP,addr:0,lo:val(args[0],cpu.slots),hi:0};}if(args.length!==3)throw Error(mn+' takes bit, zero destination, one destination');return {op:OP[mn],addr:val(args[0],cpu.dataBits),lo:val(args[1],cpu.slots),hi:val(args[2],cpu.slots)};});
 while(program.length<cpu.slots)program.push({op:0,addr:0,lo:0,hi:0});return program;
}

export const format=cpu=>Object.freeze([['op',2],['addr',cpu.aw??Math.log2(cpu.dataBits)],['lo',cpu.pw??Math.log2(cpu.slots)],['hi',cpu.pw??Math.log2(cpu.slots)]]);
export function encodeProgram(cpu,program){
 if(program.length!==cpu.slots)throw Error('ROM word count mismatch');
 const fields=format(cpu),wordBits=fields.reduce((s,[,w])=>s+w,0),rom=new Uint8Array(cpu.slots*wordBits);
 let j=0;for(const w of program)for(const [field,width] of fields){
  if(!Number.isInteger(w[field])||w[field]<0||w[field]>=2**width)throw Error('Word out of range');
  for(let b=0;b<width;b++)rom[j++]=(w[field]>>b)&1;
 }return rom;
}
export function decodeProgram(cpu,rom){
 const fields=format(cpu),wordBits=fields.reduce((s,[,w])=>s+w,0);
 if(rom.length!==cpu.slots*wordBits||Array.from(rom).some(v=>v!==0&&v!==1))throw Error('Invalid ROM bit image');
 let j=0;return Array.from({length:cpu.slots},()=>Object.fromEntries(fields.map(([field,width])=>{let v=0;for(let i=0;i<width;i++)v+=rom[j++]*2**i;return [field,v];})));
}
export function wordView(cpu,word){return format(cpu).map(([field,width])=>word[field].toString(2).padStart(width,'0')).join(' ');}
