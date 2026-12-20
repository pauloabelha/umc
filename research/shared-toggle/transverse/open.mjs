// The screen-2 driver is shared. Only two fixed boxes are removed.
import {experiment, words} from './trials.mjs';
import {receiver, openShelf} from './receiver.mjs';

const hz = Number(process.argv[2]);
const bit = process.argv[3];
const build = process.argv[4] === 'lip' ? receiver : openShelf;
for (const control of ['intact','no-shelves','no-floor']) {
  for (const word of control === 'intact' ? words : ['ST','TS']) {
    console.log(JSON.stringify(await experiment({hz,bit,word,control},build)));
  }
}
