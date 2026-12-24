import {readFileSync,writeFileSync} from 'node:fs';
const d=JSON.parse(readFileSync(process.argv[2],'utf8'));
const header='/-! Generated static routing data from build-regalu.mjs. Do not edit\nmanually; all behavior is separately checked in RegisterALU. -/\nnamespace MarbleCore.RegisterALUData\n';
const fields=[['routes','List (List Nat)'],['entries','List Nat'],['markerReady','List Nat'],['continuation','List (List Nat)']];
writeFileSync(process.argv[3],header+fields.map(([k,t])=>`def ${k} : ${t} := ${JSON.stringify(d[k])}\n`).join('')+'end MarbleCore.RegisterALUData\n');
