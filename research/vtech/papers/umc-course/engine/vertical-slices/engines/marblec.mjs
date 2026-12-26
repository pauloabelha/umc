import assert from 'node:assert/strict';
import {parseMarbleC} from '../../marblec.mjs';

/** Independent source execution for the first lesson. Unsupported syntax
 * is rejected rather than silently evaluated by the hardware. */
export function runMarbleC(source) {
  const ast=parseMarbleC(source),state={};
  for(const d of ast.declarations){
    assert.equal(d.type,'bit','Source lesson supports bit declarations only');
    assert.ok(d.value===0||d.value===1);assert.ok(!Object.hasOwn(state,d.name));state[d.name]=d.value;
  }
  const steps=[],initial={...state};let halted=false;
  for(const s of ast.body){
    if(s.tag==='flip'){
      assert.ok(Object.hasOwn(state,s.name));state[s.name]=1-state[s.name];
    }else if(s.tag==='halt'){halted=true;}else throw Error('Unsupported source lesson '+s.tag);
    steps.push({statement:s.tag,span:s.span,state:{...state},halted});
    if(halted)break;
  }
  assert.ok(halted,'Explicit source HALT required for this lesson');
  return {initial,steps,final:{...state},halted};
}
