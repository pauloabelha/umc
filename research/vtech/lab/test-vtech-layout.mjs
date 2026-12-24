import assert from 'node:assert/strict';
import {makeCPU} from './bit-cpu.mjs';
import {compileGame} from './tic-tac-toe.mjs';
import {lowerToLattice,validateLatticePlan} from './vtech-layout.mjs';
const rows=[];for(const [name,c] of [['small CPU',makeCPU()],['MarbleC CPU',makeCPU({slots:16})],['hardwired game',compileGame()]]){
 for(const strategy of ['height-bands','depth-lanes']){const p=lowerToLattice(c,{strategy});assert.equal(p.physicalReady,false);
 assert.equal(p.routes.length,c.wire.length+1+p.stats.merges);
 const broken=structuredClone(p);if(strategy==='height-bands')broken.routes[1].band=[...broken.routes[0].band];else broken.routes[1].lane=broken.routes[0].lane;assert.throws(()=>validateLatticePlan(broken,c));
 rows.push({name,strategy,stats:p.stats,negativeBandRejected:true,unresolved:p.unresolved});}
}
console.log(JSON.stringify(rows,null,2));
