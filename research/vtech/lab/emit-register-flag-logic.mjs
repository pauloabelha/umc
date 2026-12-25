// Only topology, actual ready marker state and public port addresses.
// No arithmetic answer, expected trace or measured costs are emitted.
import {buildFlagLogic} from './register-flag-logic.mjs';
import {readFileSync} from 'node:fs';
const reg=JSON.parse(readFileSync(process.argv[2]??new URL('./register-cell.json',import.meta.url),'utf8'));
const x=buildFlagLogic(reg);
console.log(`/-! Generated static graph from emit-register-flag-logic.mjs.
    Arithmetic and costs are independently checked in RegisterFlagLogic. -/
namespace MarbleCore.RegisterFlagLogicData
def routes : List (List Nat) := ${JSON.stringify(x.routes)}
def entries : List Nat := ${JSON.stringify(x.entries)}
def markerReady : List Nat := ${JSON.stringify(x.markerReady)}
def continuation : List (List Nat) := ${JSON.stringify(x.continuation)}
end MarbleCore.RegisterFlagLogicData
`);
