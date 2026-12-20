// The compiler consumes only a program, case widths, and initial bits.
// The interpreter below is generic: one leaf position and one next edge.
import assert from "node:assert/strict";
import {execFileSync} from "node:child_process";
import {readFileSync} from "node:fs";
import {fileURLToPath} from "node:url";

const archive = readFileSync(new URL("../counter/compiled-counter.mjs", import.meta.url),"utf8");
const end = archive.indexOf("const words = [");
assert(end > 0);
const {bank} = await import("data:text/javascript;base64,"+Buffer.from(archive.slice(0,end)+"\nexport {bank};").toString("base64"));
const tag = JSON.parse(execFileSync("python3",[fileURLToPath(new URL("./archive_tag.py",import.meta.url))],{
  encoding:"utf8", env:{...process.env,PYTHONDONTWRITEBYTECODE:"1"}
}));
const own = (obj, key) => Object.hasOwn(obj,key);
const bankIds = ["A","B"];
const tagLeaves = ["P0","P1","X0","X1","Y0","Y1"];
const terminal = x => x.startsWith("stop/");

export function compile(program, widths, words) {
  assert(widths.length === 2 && words.length === 2);
  const bits = {}, leaf = {}, node = {}, wire = {};
  function add(obj, key, val) {
    assert(!own(obj,key),"duplicate: "+key);
    obj[key] = val;
  }
  function addLeaf(name, region, index, old) {
    add(bits,name,+old); add(leaf,name,[region,index]);
  }
  function connector(name, destination, event) {
    assert(!terminal(name) && Array.isArray(event));
    add(node,name,event); add(wire,name,destination);
  }
  const pc = i => i < program.length ? `pc/${i}` : "stop/halt";
  const start = (i,key) => `T${i}/${tag.entry[key]}`;
  const reader = (i,lane) => i < program.length ? start(i,"read"+lane) : "stop/no-mark/"+lane;
  const bankEntry = {};
  for (const [r,side] of bankIds.entries()) {
    const width = widths[r];
    assert(Number.isSafeInteger(width) && width > 0);
    assert(words[r].length === width && words[r].every(b=>b===0||b===1));
    for (const [i,l] of tagLeaves.entries()) addLeaf(side+"/"+l,r,i,i >= 2);
    for (const [i,bit] of words[r].entries())
      for (const [j,f] of bankIds.entries()) addLeaf(side+"/"+f+i,r,6+2*i+j,bit);
    for (const [from,to] of Object.entries(bank(width,true))) {
      if (from === "INC" || from === "DEC") bankEntry[side+"/"+from] = side+"/"+to;
      else add(wire,side+"/"+from,side+"/"+to);
    }
    for (const [id,out,lane] of [[0,"inc-ok",0],[1,"zero",0],[2,"dec-positive",1],[3,"overflow",null]])
      connector(side+"/out:"+out,lane === null?"stop/capacity/"+side:reader(0,lane),[2,r,id]);
  }
  for (const [i,{op,side,target}] of program.entries()) {
    assert(bankIds.includes(side) && (op === "INC" || op === "DEC"));
    assert(op === "INC" || (Number.isSafeInteger(target) && target >= 0));
    const scope = `T${i}/`;
    for (const [j,bit] of tag.bits.entries()) addLeaf(scope+j,i+2,j,bit);
    const arm = "arm/"+i, ret0 = `return/0/${i}`, ret1 = `return/1/${i}`;
    const returns = {
      r00:reader(i+1,0), r01:start(i,"clear0"), r10:reader(i+1,1), r11:start(i,"clear1"),
      f0:arm, f1:ret0, f2:ret1
    };
    for (const [from,to] of Object.entries(tag.links))
      add(wire,scope+from,to.startsWith("out:")?returns[to.slice(4)]:scope+to);
    connector(pc(i),start(i,"arm"),[0,i,0]);
    connector(arm,bankEntry[side+"/"+op],[1,i,0]);
    connector(ret0,pc(i+1),[3,i,0]);
    connector(ret1,op === "DEC"?pc(target):"stop/impossible-inc-lane",[3,i,1]);
  }
  const entries = Object.keys(node);
  for (const k of Object.keys(bits)) entries.push(k+"T",k+"S");
  const incoming = new Set(entries);
  for (const [from,to] of Object.entries(wire))
    assert(terminal(to) || incoming.has(to), `wire to missing inlet: ${from} -> ${to}`);
  for (const k of Object.keys(leaf))
    for (const suffix of ["T","S0","S1"]) assert(own(wire,k+suffix),k+suffix);
  return {bits, leaf, node, wire, entry:pc(0)};
}

export function execute(board, maxTicks, cut = null, maxInstructions = Infinity) {
  const bits = {...board.bits};
  let pos = board.entry;
  const events = [], checkpoints = [{after:0, port:pos,bits:{...bits}}];
  while (!terminal(pos) && checkpoints.length <= maxInstructions) {
    assert(events.length < maxTicks, "observation bound exhausted at "+pos);
    let event, source;
    if (own(board.node,pos)) {
      event = {connector:board.node[pos]};
      source = pos;
    } else {
      const name = pos.slice(0,-1), mode = pos.at(-1), old = bits[name];
      assert((mode === "S" || mode === "T") && (old === 0 || old === 1),pos);
      event = {leaf:[...board.leaf[name], mode === "S", Boolean(old)]};
      source = mode === "S" ? pos+old : pos;
    }
    if (source !== cut) assert(own(board.wire,source), "missing wire "+source);
    if (own(event,"leaf")) bits[pos.slice(0,-1)] ^= 1;
    const next = source === cut ? "stop/cut/"+source : board.wire[source];
    events.push({from:pos,source,next,...event});
    pos = next;
    if (terminal(pos) || pos.startsWith("pc/"))
      checkpoints.push({after:events.length,port:pos,bits:{...bits}});
  }
  return {terminal:pos,events,checkpoints,bits};
}
