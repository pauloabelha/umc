import {m08Dynamics} from './dynamics.mjs';
for(const start of [0,1]){const s=await m08Dynamics(start);for(let i=0;i<6;i++){s.drop();for(let j=0;j<2500&&!s.ready;j++)s.step();console.log(start,i,s.pose,s.angle,s.ready,s.exit,s.ball);if(!s.ready)break;}console.log(s.events);s.dispose();}
