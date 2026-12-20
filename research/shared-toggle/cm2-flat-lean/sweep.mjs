import assert from "node:assert/strict";
import {compile,execute} from "./compile.mjs";
const word = (width,n) => Array.from({length:width},(_,j)=>(n>>j)&1);
const emptyCount = {runs:0, checkpoints:0, halt:0, capacity:0, bounded:0, zero:0, positive:0, inc:0};
const counts = {...emptyCount};
const budget=12;

function verify(program,widths,input) {
  const board = compile(program,widths,widths.map((w,i)=>word(w,input[i])));
  const got = execute(board,8000,null,budget);
  let pos = program.length ? "pc/0" : "stop/halt";
  const values = [...input];
  const project = ({port,bits}) => {
    const decoded = ["A","B"].map((side,r) => word(widths[r],0).reduce((n,_,j)=>{
        assert.equal(bits[side+"/A"+j],bits[side+"/B"+j]);
        return n + 2**j * bits[side+"/A"+j];
      },0));
    const tags = Object.entries(bits).filter(([name])=>name.startsWith("T"));
    for (const [key,bit] of Object.entries(board.bits))
      if (/^[AB]\/[PXY]/.test(key)) assert.equal(bits[key],bit);
    return {port,decoded,tags};
  };
  let i=0, expectedPending = -1;
  for (const snapshot of got.checkpoints) {
    const {port,decoded,tags} = project(snapshot);
    assert.equal(port,pos);
    assert.deepEqual(decoded,values);
    for (const [name,bit] of tags) {
      const [region,site] = name.slice(1).split("/").map(Number);
      const armed = region === expectedPending && [0,1,16,17].includes(site);
      assert.equal(bit,armed ? 1 : board.bits[name], name);
    }
    counts.checkpoints++;
    if (++i === got.checkpoints.length) break;
    assert(pos.startsWith("pc/"));
    const pc = Number(pos.slice(3)), {side,op,target} = program[pc];
    const r = side === "A" ? 0 : 1;
    let next = pc+1;
    if (op === "INC") {
      counts.inc++; values[r]++;
      if (values[r] === 2**widths[r]) {
        values[r] = 0;
        pos = "stop/capacity/"+side;
        expectedPending = pc;
        continue;
      }
    } else if (values[r] === 0) counts.zero++;
    else {counts.positive++; values[r]--; next = target;}
    pos = next < program.length ? "pc/"+next : "stop/halt";
  }
  assert.equal(got.terminal,pos);
  if (pos === "stop/halt") counts.halt++;
  else if (pos.startsWith("stop/capacity/")) counts.capacity++;
  else {
    assert.equal(i,budget+1);
    counts.bounded++;
  }
  counts.runs++;
}

function* programs(len, todo=len) {
  if (!todo) {yield [];return;}
  for (const tail of programs(len,todo-1)) {
    for (const side of ["A","B"]) {
      yield [{op:"INC",side},...tail];
      for (let target=0; target<=len; target++) yield [{op:"DEC",side,target},...tail];
    }
  }
}
for (let length=0; length<=2; length++)
  for (const prog of programs(length))
    for (const a of [1,2]) for (const b of [1,2])
      for (let x=0; x<2**a; x++) for (let y=0; y<2**b; y++)
        verify(prog,[a,b],[x,y]);
assert.deepEqual(counts.runs,2556);
console.log(JSON.stringify(counts,null,2));
