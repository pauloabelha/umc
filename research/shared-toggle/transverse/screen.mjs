import {fixture, rates, starts} from './model.mjs';

const approaches = {
  upperNear:[.09,.11,.0785], upperFar:[.09,.11,.1015],
  S:null, T:[.09,.08,.0785],
};
const rows = [];
for (const hz of rates) for (const bit of starts) {
  for (const [input, position] of Object.entries(approaches)) {
    const f = await fixture(bit,hz);
    try {
      const run = f.measure(position);
      const near = input === 'T' || input === 'upperNear';
      const clearance = run.exit ? (near ? 90 - run.exit.mm[2] : run.exit.mm[2] - 90) - 11 : null;
      rows.push({hz,bit,input,...run,clearance,whole:run.pass && clearance >= 0});
    } finally { f.dispose(); }
  }
}
console.log(JSON.stringify(rows,null,2));
