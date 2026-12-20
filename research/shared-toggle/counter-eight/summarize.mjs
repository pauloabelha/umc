import {readFileSync, writeFileSync} from 'node:fs';
import {join} from 'node:path';
import {gzipSync, gunzipSync} from 'node:zlib';
import {verify} from './verify.mjs';

const directory = process.argv[2];
// With no argument audit the archived measurements without the physics engine.
const archive = directory ? null : JSON.parse(gunzipSync(readFileSync(
  new URL('./receipt.json.gz', import.meta.url))));
const rows = [];
for (const control of ['intact', 'return-cut']) {
  for (const hz of [960,1920]) {
    for (const initial of [0,1,2,3]) {
      const file = `${initial}-${hz}-${control}.json`;
      const row = directory ? JSON.parse(readFileSync(join(directory, file))) : archive[rows.length];
      if (row.initial !== initial || row.hz !== hz || row.control !== control) throw Error(file);
      rows.push(row);
    }
  }
}
if (archive && archive.length !== rows.length) throw Error('Unexpected archive length');
const summary = rows.map(verify);
const report = JSON.stringify(summary, null, 2) + '\n';
if (directory) {
  writeFileSync(join(directory,'receipt.json.gz'), gzipSync(JSON.stringify(rows)+'\n', {level:9}));
  writeFileSync(join(directory,'summary.json'), report);
  for (const row of summary) {
    const {initial,hz,control,pass,words,errors} = row;
    console.log(hz, initial, control, pass, words.join(' '), errors.join(', '));
  }
} else {
  process.stdout.write(report);
}
if (summary.some(s=>!s.pass)) process.exitCode = 1;
