import assert from 'node:assert/strict';
import {makeCPU,assemble,loadCPU,BitCPU,HALT} from './bit-cpu.mjs';
import {gameAssembly,INPUT,STATUS,TURN} from './cpu-tic-tac-toe.mjs';
import {compileMarbleGame} from './marblec-game.mjs';
const strategy=process.argv[2]??'shared-decode';const cpu=makeCPU({dataBits:32,slots:128,strategy}),compiled=process.argv.includes('--marblec')?compileMarbleGame(cpu):null,program=compiled?compiled.program:assemble(cpu,gameAssembly());
const init=loadCPU(cpu,program,0),lines=[[0,1,2],[3,4,5],[6,7,8],[0,3,6],[1,4,7],[2,5,8],[0,4,8],[2,4,6]];
let calls=0,crossings=0,max=0,boundaries=0;
function value(m,i){return m.bits[cpu.copies['D'+i][0]];}
function setInput(m,square){assert.ok(m.cursor===HALT||m.cursor===cpu.entries[0]);for(const [j,b] of INPUT.entries()){const i=cpu.copies['D'+b][0],v=(square>>j)&1;m.bits[i]=v;m.bits[i+1]=v;}m.cursor=cpu.entries[0];}
function board(m){return Array.from({length:9},(_,i)=>value(m,i)?'X':value(m,i+9)?'O':'');}
function play(m,square,oracle,turn){
 const old=m.crossings,wasOccupied=Boolean(oracle[square]);if(!wasOccupied)oracle[square]=turn;
 const outcome=wasOccupied?'invalid':lines.some(l=>l.every(j=>oracle[j]===turn))?turn:oracle.every(Boolean)?'draw':null;
 setInput(m,square);for(let i=0;i<150&&m.cursor!==HALT;i++){const before=m.observe(),w=program[before.pc],v=Math.floor(before.data/2**w.addr)%2;const expected=w.op===0?{pc:null,halt:true,data:before.data}:w.op===1?{pc:w.lo,halt:false,data:before.data}:{pc:v?w.hi:w.lo,halt:false,data:w.op===3?before.data+(v?-1:1)*2**w.addr:before.data};assert.deepEqual(m.instruction(),expected);boundaries++;}
 assert.equal(m.cursor,HALT);assert.deepEqual(board(m),oracle);
 for(const [name,b] of Object.entries(STATUS))assert.equal(value(m,b),Number(outcome===name));
 assert.equal(value(m,TURN),Number((outcome?turn:turn==='X'?'O':'X')==='O'));
 // All storage copies and every transient phase bit restored at the halt.
 assert.deepEqual(m.bits,loadCPU(cpu,program,m.observe().data));
 calls++;crossings+=m.crossings-old;max=Math.max(max,m.crossings-old);
 return outcome;
}
const fixed=[[0,0,3,1,4,2],[0,4,1,2,6,3,5,7,8],[0,1,3,4,8,7]];
for(const moves of fixed){const m=new BitCPU(cpu,init),o=Array(9).fill('');let turn='X';for(const s of moves){const r=play(m,s,o,turn);if(r&&r!=='invalid')break;if(!r)turn=turn==='X'?'O':'X';}}
let seed=41;const rand=n=>{seed=(1664525*seed+1013904223)>>>0;return seed%n;};
for(let trial=0;trial<40;trial++){const m=new BitCPU(cpu,init),o=Array(9).fill('');let turn='X';for(let attempt=0;attempt<40;attempt++){const s=rand(9),r=play(m,s,o,turn);if(r&&r!=='invalid')break;if(!r)turn=turn==='X'?'O':'X';}}
console.log(JSON.stringify({strategy,scope:'ideal bit CPU; external input selector writes only four paired input latches at stopped boundary; no verified hardware',dataBits:32,programWords:128,source:compiled?'MarbleC':'hand assembly',usedWords:compiled?.words??gameAssembly().split('\n').length,sites:cpu.initial.length,wires:cpu.wire.length,moveRequests:calls,checkedInstructionBoundaries:boundaries,crossings,maxCrossingsPerMove:max},null,2));
