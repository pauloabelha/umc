import {initPhysics,createLab} from './physics.mjs';
import assert from 'node:assert/strict';
await initPhysics();
for(const kind of ['m56','m18']){
 for(const [material,field] of kind==='m56'?[['metal',6],['ordinary',6],['metal',0]]:[['ordinary',6],['metal',6]]){
 const l=createLab(kind);l.field=field;assert(l.drop(material));assert(!l.drop(material));for(let i=0;i<960*4;i++)l.step();if(kind==='m56'){assert.equal(l.balls[0].seen,material==='metal'&&field>0);assert(l.ports.every(p=>!p.ok));assert(l.balls[0].escaped);}
 console.log(JSON.stringify({kind,material,field,port_checks:l.ports,events:l.events,final:l.balls[0].body.translation(),rotation:l.body?.rotation()}));l.free();}
}
let l=createLab('m56');l.field=6;assert(l.drop('ordinary',.35,-.08));for(let i=0;i<720;i++)l.step();assert(l.drop('metal',.35,.08));for(let i=0;i<960*4;i++)l.step();assert.deepEqual(l.balls.map(b=>b.seen),[false,true]);console.log(JSON.stringify({mixed:l.events,states:l.balls.map(b=>({material:b.material,envelope:b.seen,departed:b.drop}))}));l.free();
