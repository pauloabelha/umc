// Public port registry for the same fixed word graph. The order is checked
// against the Lean typed wrapper. It supplies an external control entrance;
// it does not dynamically choose any path after the marble has entered.
import {buildRegLogicWord} from './register-logic-word.mjs';
export const externalOps=Object.freeze([0,1,2,3,4,5,8,9,10]);
export function buildTypedRegLogicWord(width,reg){
 const g=buildRegLogicWord(width,reg);
 const entries=[g.entry('add',0),g.entry('add',1),g.entry('sub',0),g.entry('sub',1)];
 for(let k=0;k<width;k++)for(const op of externalOps)entries.push(g.localEntry(width-1-k,op));
 return {...g,entries};
}
