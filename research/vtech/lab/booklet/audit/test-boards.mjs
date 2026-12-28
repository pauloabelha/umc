// Compile literal correspondence examples in the same Lean invocation as
// the nine contracts. The pinned proof files are untouched.
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {execFileSync} from 'node:child_process';
import {direct,newRun} from '../model.mjs';

const version = execFileSync('lean',['--version'],{encoding:'utf8'}).trim();
assert.match(version,/version 4\.24\.0,/);
const lines = [readFileSync(new URL('Boards.lean',import.meta.url),'utf8'),'open Booklet'];
const tables = {
  bit:'bitW', loop:'loopW', counter:'counterW', inc:'incW', dec:'decW',
  decjz:'guardW', shared:'sharedW', bidirectional:'pairW', 'fixed-counter':'sixW'
};
const cases = [];
for (const lesson of direct) for (const input of lesson.inputs) {
  const r = newRun(lesson,input), table = tables[lesson.direct];
  const {initial,entry,wire} = r.u, [v,op] = input;
  const code = initial.length===1 ? 'bit '+Boolean(v) :
    ({2:'digits',4:'pair',6:'six'})[initial.length]+' '+v;
  const address = op ? 'entry '+(op==='inc') : 0;
  lines.push('example : '+table+' = ['+wire+'] ∧ '+code+' = ['+initial+'] ∧ '+
    '('+address+' : Int) = '+entry+' := by decide');
  do { r.step(); } while (!r.laps);
  const stop = ['counter','loop'].includes(lesson.direct) ? '(· == 0)' :
    lesson.direct==='shared' ? '(fun _ => true)' : 'terminal';
  lines.push('example : first '+table+' '+stop+' '+r.net.calls+
    ' ('+address+','+code+') = some ('+r.net.cursor+',['+r.net.bits+']) := by decide');
  cases.push({lesson:lesson.id,input,entry,initial:[...initial],exit:r.net.cursor,
    after:[...r.net.bits],visits:r.net.calls});
}
const audit = execFileSync('lean',['-DwarningAsError=true','--stdin'],
  {encoding:'utf8',input:lines.join('\n')});
assert.doesNotMatch(audit,/sorryAx|native_decide/);
assert.equal(audit.match(/Booklet\./g)?.length,12);
assert.equal(cases.length,38);
console.log(JSON.stringify({version,audit,correspondences:cases.length*2,cases}));
