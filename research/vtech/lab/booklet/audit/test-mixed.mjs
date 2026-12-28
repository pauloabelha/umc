// Every length-12 request word, both boards, every initial register. Holding
// helpers across the next launch is intentional. No terminal implies rest.
import assert from 'node:assert/strict';
import {direct,newRun} from '../model.mjs';
import {schedules} from '../../../papers/umc-course/engine/vertical-slices/harness.mjs';

const rows = [];
for (const [board,down] of [['fixed-counter','decjz'],['bidirectional','dec']]) {
  const lesson = direct.find(d=>d.direct === board);
  for (const schedule of schedules.slice(0,3)) {
    const row = {board,schedule,chains:0,requests:0,reusedPending:0,
      calls:0,contacts:0,debt:0,exits:{},example:[]};
    for (let value=0; value<4; ++value) for (let word=0; word<4096; ++word) {
      const op = k => ((word >> k) & 1) ? down : 'inc';
      const r = newRun(lesson,[value,op(0)],schedule);
      let v = value;
      for (let k=0; k<12; ++k) {
        const up = op(k)==='inc';
        const {net} = r;
        if (k) {
          if (net.debt) row.reusedPending++;
          r.admit(op(k));
        }
        assert.equal(net.cursor,up ? 3 : 1);
        const start = net.contacts;
        let visits = 0;
        do { r.step(); assert.ok(++visits<=12); } while (!r.done);
        assert.equal(net.cursor,up ? (v===3 ? -3 : -2) : (v===0 ? -4 : -5));
        v = up ? (v+1)%4 : down==='dec' ? (v+3)%4 : Math.max(v-1,0);
        assert.equal(r.observed.data,v);
        row.exits[net.cursor]=(row.exits[net.cursor]??0)+1;
        row.requests++;
        if (value===3 && word===0x669) row.example.push({op:op(k),exit:net.cursor,
          value:v,visits,contacts:net.contacts-start,debt:net.debt,bits:[...net.bits],
          stages:[...net.stages]});
      }
      row.chains++;
      row.calls+=r.net.calls;
      row.contacts+=r.net.contacts;
      row.debt+=r.net.debt;
    }
    rows.push(row);
  }
}
console.log(JSON.stringify(rows,null,2));
