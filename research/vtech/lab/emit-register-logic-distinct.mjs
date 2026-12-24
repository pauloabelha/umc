// Only topology, actual ready marker state and public port addresses.
// No arithmetic answer, expected trace or measured costs are emitted.
import {buildDistinctLogic} from './register-logic-distinct.mjs';
import {readFileSync} from 'node:fs';
const reg=JSON.parse(readFileSync(process.argv[2]??new URL('./register-cell.json',import.meta.url),'utf8'));
const x=buildDistinctLogic(reg);
console.log(`/-! Generated static graph from emit-register-logic-distinct.mjs.
    Arithmetic and costs are independently checked in RegisterLogicDistinct. -/
namespace MarbleCore.RegisterLogicDistinctData
def routes : List (List Nat) := ${JSON.stringify(x.routes)}
def entries : List Nat := ${JSON.stringify(x.entries)}
def markerReady : List Nat := ${JSON.stringify(x.markerReady)}
def continuation : List (List Nat) := ${JSON.stringify(x.continuation)}
end MarbleCore.RegisterLogicDistinctData
`);
