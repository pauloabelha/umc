import assert from 'node:assert/strict';
import {compileGame,MarbleGame,EXIT} from './tic-tac-toe.mjs';
const circuit=compileGame();
const lines=[[0,1,2],[3,4,5],[6,7,8],[0,3,6],[1,4,7],[2,5,8],[0,4,8],[2,4,6]];
let transitions=0,maxVisits=0,invalid=0,terminal=0;const seen=new Set();
function dfs(game){
 const s=game.observe(),key=s.board.map(x=>x||'.').join('')+s.turn;
 if(seen.has(key))return;seen.add(key);
 if(s.exit!==null&&![EXIT.WAIT,EXIT.INVALID].includes(s.exit))return;
 for(let i=0;i<9;i++){
  const n=new MarbleGame(circuit,game.bits),board=[...s.board];const occupied=Boolean(board[i]);if(!occupied)board[i]=s.turn;
  const expected=occupied?EXIT.INVALID:lines.some(l=>l.every(j=>board[j]===s.turn))?EXIT[s.turn]:board.every(Boolean)?EXIT.DRAW:EXIT.WAIT;
  const actual=n.run(i);assert.equal(actual,expected);assert.deepEqual(n.observe().board,board);assert.equal(n.observe().turn,expected===EXIT.WAIT?(s.turn==='X'?'O':'X'):s.turn);
  // No hidden marker may survive a completed call; compare every site against
  // the canonical initialized pattern for that logical board, including copies.
  const canonical=circuit.initial.slice();
  for(const [bit,replicas] of Object.entries(circuit.copies)){
   const v=bit==='turn'?Number(n.observe().turn==='O'):Number(n.observe().board[Number(bit.slice(1))]===bit[0]);
   for(const r of replicas){canonical[r]=v;canonical[r+1]=v;}
  }
  assert.deepEqual(n.bits,canonical,'All duplicate readers and return flags must be canonical');
  transitions++;maxVisits=Math.max(maxVisits,n.visits);if(occupied){invalid++;assert.deepEqual(n.bits,game.bits);}else if(actual!==EXIT.WAIT)terminal++;
  if(actual===EXIT.WAIT)dfs(n);
 }
}
dfs(new MarbleGame(circuit));
const broken={...circuit,wire:circuit.wire.slice()};const first=broken.entries[0]>>1;broken.wire[first*3+2]=EXIT.X;const failed=new MarbleGame(broken);assert.notEqual(failed.run(0),EXIT.WAIT);
console.log(JSON.stringify({sites:circuit.initial.length,wires:circuit.wire.length,distinctNonterminalPositions:seen.size,transitions,invalid,terminal,maxVisits,brokenWireRejected:true},null,2));
