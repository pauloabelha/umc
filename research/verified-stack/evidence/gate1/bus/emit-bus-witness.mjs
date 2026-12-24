// Produce small kernel-reduction chunks from an *untrusted* native
// receipt. Every literal event is checked by Lean, and chunk boundaries
// are themselves whole concrete retained arrays. This is not a proof
// about an oracle or a compressed guessed macro.
import assert from 'node:assert/strict';
import {readFileSync,writeFileSync,mkdirSync} from 'node:fs';
import {join} from 'node:path';
const m=JSON.parse(readFileSync(process.argv[2],'utf8')),d=JSON.parse(readFileSync(process.argv[3],'utf8')),dir=process.argv[4];
mkdirSync(dir,{recursive:true});
const chunkSize=24, ends=m.checkpoints.map(x=>x.steps);
let cfgs=[{pos:d.start,state:d.initial}],segments=[],phaseGroups=[],start=0,idx=0,st=d.initial.slice();
for(const end of ends){
 const group=[];
 while(start<end){
  const stop=Math.min(end,start+chunkSize),es=d.events.slice(start,stop);
  let cursor=cfgs.at(-1).pos;
  for(const e of es){assert.equal(2*e.site+e.inlet,cursor);assert.equal(st[e.site],e.old);
   assert.equal(e.new,1-e.old);assert.equal(e.outlet,e.inlet?2:e.old);
   assert.equal(m.routes[e.site][e.outlet],e.next);st[e.site]=e.new;cursor=e.next;}
  segments.push(es);cfgs.push({pos:cursor,state:st.slice()});group.push(idx++);start=stop;
 }
 phaseGroups.push(group);
}
assert.deepEqual(cfgs.at(-1).state,d.expected);assert.equal(cfgs.at(-1).pos,d.finish);
const pos=p=>`positionCode ${p}`;
const list=x=>'['+x.join(',')+']',event=e=>`⟨${e.site},${e.inlet},${e.old},${e.outlet},${e.new},${pos(e.next)}⟩`;
let text='import Bus\n\nnamespace MarbleCore.BusWitnessData\nopen PriorArt Certificate HierarchicalReceipt MarbleCore.Bus\n';
for(const [i,c] of cfgs.entries())text+=`def cfg${i} : Config := ⟨${pos(c.pos)},${list(c.state)}⟩\n`;
for(const [i,es] of segments.entries())text+=`def seg${i} : List Event := ${list(es.map(event))}\n`;
for(const [i,g] of phaseGroups.entries())text+=`def phase${i+1} : List Event := ${g.map(j=>'seg'+j).join(' ++ ')}\n`;
text+='def events : List Event := phase1 ++ phase2 ++ phase3 ++ phase4\nend MarbleCore.BusWitnessData\n';
writeFileSync(join(dir,'BusWitnessData.lean'),text);
for(const [i,g] of phaseGroups.entries()){
 let f=`import BusWitnessData\n\nnamespace MarbleCore.BusWitnessPhase${i+1}\nopen PriorArt Certificate HierarchicalReceipt MarbleCore.Bus MarbleCore.BusWitnessData\nset_option maxRecDepth 30000\nset_option maxHeartbeats 0\n`;
 for(const j of g)f+=`theorem seg${j}_ok : replay circuit seg${j} cfg${j} = some cfg${j+1} := by decide +kernel\n`;
 const first=g[0],last=g.at(-1)+1;
 f+=`theorem phase_ok : replay circuit phase${i+1} cfg${first} = some cfg${last} := by\n  simp only [phase${i+1},replay_append,${g.map(j=>'seg'+j+'_ok').join(',')},Option.bind_some]\n#print axioms phase_ok\nend MarbleCore.BusWitnessPhase${i+1}\n`;
 writeFileSync(join(dir,`BusWitnessPhase${i+1}.lean`),f);
}
const cidx=phaseGroups.map(p=>p.at(-1)+1);
const [c1,c2,c3,c4]=cidx;
let f=`import BusWitnessPhase1\nimport BusWitnessPhase2\nimport BusWitnessPhase3\nimport BusWitnessPhase4\n\nnamespace MarbleCore.BusWitness\nopen PriorArt Certificate Common HierarchicalReceipt TypedElaboration OneBarrelReceiptAdapter MarbleCore.Bus MarbleCore.BusWitnessData\nset_option maxRecDepth 30000\nset_option maxHeartbeats 0\n\ndef witnessInput : Logical := ⟨1,1,2,3,0⟩\ndef witnessOutput : Logical := ⟨1,1,1,3,1⟩\ntheorem initial_exact : cfg0 = beginState witnessInput 6 := by decide +kernel\ntheorem final_exact : cfg${c4} = finishState witnessInput 6 := by decide +kernel\ntheorem specification_exact : specification witnessInput 6 = (witnessOutput,23) := by decide\n`;
for(const [i,cp] of m.checkpoints.entries()){
 f+=`theorem ${cp.label}_ready : cfg${cidx[i]} = ⟨positionCode ${cp.cursor},retained (⟨${cp.values.join(',')}⟩ : Logical)⟩ := by decide +kernel\n`;
 f+=`theorem ${cp.label}_steps : (${Array.from({length:i+1},(_,j)=>'phase'+(j+1)).join(' ++ ')}).length = ${cp.steps} := by decide\n`;
}
f+=`theorem carry_observed : (events[${m.carryWitness}]?).map Event.next = some (positionCode ${m.aluExitProjection[1]}) := by decide +kernel\n\ntheorem literal_trace : replay circuit events (beginState witnessInput 6) = some (finishState witnessInput 6) := by\n  rw [←initial_exact,←final_exact]\n  simp only [events,replay_append,BusWitnessPhase1.phase_ok,BusWitnessPhase2.phase_ok,BusWitnessPhase3.phase_ok,BusWitnessPhase4.phase_ok,Option.bind_some]\n\ntheorem exact_steps : events.length = ${m.expectedWitness.visits} := by decide\ntheorem exact_charge : (events.map (fun e => cost (e.inlet == 1))).sum = ${m.expectedWitness.charged} := by decide +kernel\ntheorem first_exit : FirstExit (advance (flatten blueprint)) (fun z => ready z = true)\n    (beginState witnessInput 6) (finishState witnessInput 6) ${m.expectedWitness.visits} := by\n  rw [flatten_exact,←exact_steps]\n  exact RippleSeries.run_first (by rw [exact_steps]; decide) (replay_sound literal_trace) rfl\n\ntheorem native (x : Native) (same : FullMatches (flatten blueprint) (beginState witnessInput 6) x)\n    (d : Nat → Schedule) :\n    let c := flatten blueprint\n    ∃ y contact, Metered c events d x y contact ∧ FullMatches c (finishState witnessInput 6) y ∧\n      MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire c) d ${m.expectedWitness.visits} x = some y ∧\n      ((List.range c.sites.length).map contact).sum +\n        ((List.range c.sites.length).map (fun i => debt (y.stages i 0))).sum =\n      ${m.expectedWitness.charged} + ((List.range c.sites.length).map (fun i => debt (x.stages i 0))).sum := by\n  obtain ⟨_,y,ct,hist,hm,run,balance⟩ := literal_native literal_trace (by rw [exact_steps]; decide) same d\n  rw [exact_steps] at run\n  rw [exact_charge] at balance\n  exact ⟨y,ct,hist,hm,run,balance⟩\n\n#print axioms literal_trace\n#print axioms first_exit\n#print axioms native\nend MarbleCore.BusWitness\n`;
writeFileSync(join(dir,'BusWitness.lean'),f);
console.log('generated',segments.length,'chunks, phase endpoints',cidx);
