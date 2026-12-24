// Compile the game to the bit CPU's assembly, not to the switch topology.
// A game call starts at PC0 with its prior retained board and input set by
// the external selector. No game-state calculation occurs in the CPU.
const LINES=[[0,1,2],[3,4,5],[6,7,8],[0,3,6],[1,4,7],[2,5,8],[0,4,8],[2,4,6]];
export const INPUT=[19,20,21,22],TURN=18,STATUS={invalid:23,X:24,O:25,draw:26};
export function gameAssembly(){
 const a=[];const emit=(label,op,bit,z,o)=>a.push(label+': '+(op==='HALT'?'HALT':op==='JMP'?'JMP '+bit:op+' '+bit+', '+z+', '+o));
 emit('start','TEST',STATUS.invalid,'select','clear_invalid');
 emit('clear_invalid','TGL',STATUS.invalid,'select','select');
 // Contract: selector inputs are 0..8. Top bit identifies square 8.
 emit('select','TEST',INPUT[3],'sel2','sq8_x');
 function selectors(b,base,label){if(b<0)return 'sq'+base+'_x';const z=b===0?'sq'+base+'_x':label+'z',o=b===0?'sq'+(base+(1<<b))+'_x':label+'o';emit(label,'TEST',INPUT[b],z,o);if(b>0){selectors(b-1,base,z);selectors(b-1,base+(1<<b),o);}}
 selectors(2,0,'sel2');
 for(let i=0;i<9;i++){
  emit('sq'+i+'_x','TEST',i,'sq'+i+'_o','invalid');
  emit('sq'+i+'_o','TEST',i+9,'sq'+i+'_turn','invalid');
  emit('sq'+i+'_turn','TEST',TURN,'sq'+i+'_writeX','sq'+i+'_writeO');
  emit('sq'+i+'_writeX','TGL',i,'X_line0_0','X_line0_0');
  emit('sq'+i+'_writeO','TGL',i+9,'O_line0_0','O_line0_0');
 }
 for(const p of ['X','O'])for(const [j,line] of LINES.entries())for(const [k,square] of line.entries()){
  const zero=j===7?'full0x':p+'_line'+(j+1)+'_0',one=k===2?'win'+p:p+'_line'+j+'_'+(k+1);
  emit(p+'_line'+j+'_'+k,'TEST',square+(p==='O'?9:0),zero,one);
 }
 for(let i=0;i<9;i++){
  const next=i===8?'draw':'full'+(i+1)+'x';
  emit('full'+i+'x','TEST',i,'full'+i+'o',next);
  emit('full'+i+'o','TEST',i+9,'next_turn',next);
 }
 emit('next_turn','TGL',TURN,'stop','stop');
 emit('invalid','TGL',STATUS.invalid,'stop','stop');
 emit('winX','TGL',STATUS.X,'stop','stop');
 emit('winO','TGL',STATUS.O,'stop','stop');
 emit('draw','TGL',STATUS.draw,'stop','stop');
 emit('stop','HALT');
 return a.join('\n');
}
