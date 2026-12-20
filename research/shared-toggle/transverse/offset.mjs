import {experiment} from './trials.mjs';
import {openShelf} from './receiver.mjs';

const hz = Number(process.argv[2]);
const bit = process.argv[3];
for (const dx of [-1,0,1]) for (const dz of [-1,0,1]) {
  for (const control of ['intact','no-shelves']) for (const word of ['STTS','TSST']) {
    const drop = [.09+dx/1000,.08,.0785+dz/1000];
    const ramp = [.09+dx/1000,.073,.005+dz/1000];
    const row = await experiment({hz,bit,word,control,drop,ramp},openShelf);
    for (const call of row.calls) {
      const {run,exits,input} = call;
      const z = run.exit?.mm[2];
      const correct = input === 'T' ? z < 90 : z > 90;
      call.offsetPass = control === 'intact' ? call.ok && correct :
        run.pass && exits.length === 1 && exits[0].port === 'through' &&
        exits[0].time - run.start <= 2.5 && exits[0].speed > 0;
    }
    console.log(JSON.stringify({...row,dx,dz}));
  }
}
