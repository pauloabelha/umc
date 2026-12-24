import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {buildRegLogicWord} from './register-logic-word.mjs';
const reg=JSON.parse(readFileSync(process.argv[2]??new URL('./register-cell.json',import.meta.url),'utf8'));
const lines=readFileSync(process.argv[3],'utf8').trim().split('\n');
const p=new Map();let count=0,numerals=0;
for(const line of lines){
 const [ws,kind,a,b]=line.split('|'),w=Number(ws);
 if(!p.has(w))p.set(w,buildRegLogicWord(w,reg));const graph=p.get(w);
 let actual;
 switch(kind){
  case 'wire':actual=graph.wire;break;
  case 'entry':actual=[graph.entry('add',0),graph.entry('add',1),graph.entry('sub',0),graph.entry('sub',1)];break;
  case 'initial':actual=graph.ready(0,0);break;
  case 'A':actual=graph.ready(2**Number(a),0);break;
  case 'B':actual=graph.ready(0,2**Number(a));break;
  default:assert.fail('Unrecognized native row');
 }
 const expected=(b??a).split(',').map(Number);
 assert.deepEqual(Array.from(actual),expected,`Width ${w} ${kind}`);
 count++;numerals+=expected.length;
}
assert.equal(p.size,24);assert.equal(count,672);
console.log('PASS all supported JS widths, complete flat wiring/entries/initial and every operand unit vector',count,'rows',numerals,'numbers');
