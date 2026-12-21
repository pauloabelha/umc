import {straightTrack} from '../../../src/components/straight-track.js';
import {crossing} from '../transverse/model.mjs';
import {trial} from './run.mjs';

const hz = Number(process.argv[2]);
const bit = process.argv[3];
const instance = straightTrack().instantiate('feed',{position:[-.24,.12,.0815]});
for (const speed of [.45,.475,.50]) for (const shift of [-1,0,1]) {
  const lip = [], fall = [];
  const feed = {
    instance,
    position:[-.22,.1311,(81.5+shift)/1000],
    velocity:[speed,0,0],
    observe(a,b) {
      const edge = crossing(a,b,0,.06,1);
      const drop = crossing(a,b,1,.08,-1);
      if (edge) lip.push(edge);
      if (drop) fall.push(drop);
    }
  };
  const {word,calls} = await trial({hz,bit,word:'RRSS'},feed);
  console.log(JSON.stringify({hz,bit,word,speed,shift,lip,fall,calls}));
}
