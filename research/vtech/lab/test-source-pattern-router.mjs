import assert from 'node:assert/strict';
import {sourcePatternRoute} from './source-pattern-router.mjs';
import {Circuit} from '../../../src/circuit.js';
import {BoundAssembly} from './bound-assembly.mjs';
import {auditStockConnections} from './stock-connector-contract.mjs';
const p=(direction,position,normal)=>({direction,position,normal,up:[0,1,0]});
const a=p('output',[0,.12,.03],[1,0,0]),b=p('input',[.30,.12,.03],[-1,0,0]);
const route=sourcePatternRoute(a,b,{first:'rail',last:'rail'});
assert.equal(route.status,'source-pattern-model-route');assert.ok(route.recipeNames.includes('B01'));
const assembly=new BoundAssembly(new Circuit(route.instances,{connections:route.wires}),{entry:{component:route.instances[0].id,port:'in'},externalInputs:[{component:route.instances[0].id,port:'in'}],externalOutputs:[{component:route.instances.at(-1).id,port:'out'}]});
assert.equal(auditStockConnections(assembly.manifest).sourcePatternOnly,true);
let visits=0;while(assembly.cursor){assembly.step();visits++;}
assert.equal(visits,route.instances.length);
const blocked=sourcePatternRoute(a,b,{first:'rail',last:'rail',allow:r=>r.recipe!=='B01',maxNodes:1000});
assert.equal(blocked.status,'unresolved');
console.log(JSON.stringify({route:route.recipeNames,visits,searchStates:route.visits,withoutJunction:'rejected',stockFitCertified:false}));
