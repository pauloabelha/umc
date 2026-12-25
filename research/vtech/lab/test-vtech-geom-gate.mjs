import {stockAssemblyGate} from './vtech-geom-gate.mjs';
import {CrystalMachine} from './crystal-engine.mjs';
import {readFileSync} from 'node:fs';
import assert from 'node:assert/strict';
const m=new CrystalMachine(JSON.parse(readFileSync(new URL('./register-cell.json',import.meta.url))),readFileSync(new URL('./programs/fibonacci.marbly',import.meta.url),'utf8'));
const a=stockAssemblyGate(m.cpu);assert.equal(a.staticStockFitReady,false);assert.equal(a.counts.nativeLeaves,262976);assert.equal(a.counts.poweredAscentSegments,150272);assert.equal(a.counts.stockLiftPieces,null);assert.ok(a.obligations.find(x=>x.id==='lift').part==='M-09');assert.ok(a.obligations.find(x=>x.id==='lever').part===null);console.log(JSON.stringify(a,null,2));
