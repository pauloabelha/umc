import {experiment} from './trials.mjs';
import {openShelf} from './receiver.mjs';
import {trial} from './tracks.mjs';

const hz = Number(process.argv[2]);
const bit = process.argv[3];

async function run(dx,dz,word,cut) {
  const drop = [.09+dx/1000,.08,.0815+dz/1000];
  const ramp = [.09+dx/1000,.073,.005+dz/1000];
  const control = cut ? 'no-floor' : 'intact';
  for (const design of ['tracks','shelves']) {
    const row = design === 'tracks' ?
      await trial(hz,bit,word,cut,dx,dz,.0815) :
      await experiment({hz,bit,word,control,drop,ramp},openShelf);
    for (const call of row.calls) {
      const z = call.run.exit?.mm[2];
      call.centerPass = call.ok && (call.input === 'T' ? z < 90 : z > 90);
    }
    console.log(JSON.stringify({...row,design,dx,dz,cut}));
  }
}

for (const dx of [-1,0,1]) for (const dz of [-1,0,1]) {
  for (const word of ['STTS','TSST']) await run(dx,dz,word,false);
}
for (const word of ['ST','TS']) await run(0,0,word,true);
