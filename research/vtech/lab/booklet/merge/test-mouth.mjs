import {createMerge} from './dynamics.mjs';
// Freeze the M03-only port test, without the still-open T10 transport stack.
// Alternate inlets and vary lateral offsets and release positions, no reset.
const p={boundaryOnly:true};for(const offset of [-.006,-.003,0,.003,.006])for(const feed of [.13,.14,.15]){const s=await createMerge(p);for(let i=0;i<10;i++){const side=i%2===0?-1:1;s.drop(side,offset,feed);for(let n=0;n<7000&&!s.ready;n++)s.step();const e=s.events.at(-1);const pass=s.ready&&e?.kind==='out'&&e.entry===side&&e.velocity[1]<0;console.log(JSON.stringify({offset,feed,i,side,pass,event:e,position:s.position}));if(!pass)break;}s.dispose();}
