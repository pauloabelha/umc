import {compileMarbleC} from './marblec.mjs';
// 32-bit data memory: two bit planes, turn, four input and four output bits.
// Source is C-like, generated only to avoid repetitive square/win clauses.
const lines=[[0,1,2],[3,4,5],[6,7,8],[0,3,6],[1,4,7],[2,5,8],[0,4,8],[2,4,6]];
export function marbleGameSource(){
 let s='';
 for(const p of ['x','o'])for(let i=0;i<9;i++)s+='bit '+p+i+';\n';
 for(const v of ['turn','in0','in1','in2','in3','invalid','xwin','owin','draw'])s+='bit '+v+';\n';
 const square=i=>'if (x'+i+' || o'+i+') { flip(invalid); halt(); } else if (turn) { flip(o'+i+'); } else { flip(x'+i+'); }';
 const select=(b,k)=>b<0?square(k):'if (in'+b+') { '+select(b-1,k+(1<<b))+' } else { '+select(b-1,k)+' }';
 const win=p=>lines.map(l=>'('+l.map(i=>p+i).join(' && ')+')').join(' || ');
 s+='if (invalid) { flip(invalid); }\n';
 s+='if (in3) { '+square(8)+' } else { '+select(2,0)+' }\n';
 s+='if (turn) { if ('+win('o')+') { flip(owin); halt(); } } else { if ('+win('x')+') { flip(xwin); halt(); } }\n';
 s+='if ('+Array.from({length:9},(_,i)=>'(x'+i+' || o'+i+')').join(' && ')+') { flip(draw); halt(); }\nflip(turn); halt();\n';
 return s;
}
export function compileMarbleGame(cpu){return compileMarbleC(marbleGameSource(),cpu);}
