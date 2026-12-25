// Bundle only immutable graph certificates, never execution traces.
import {readFileSync,writeFileSync} from 'node:fs';
const [fourteen,projection,groups,paths,dest]=process.argv.slice(2);
const json=p=>JSON.parse(readFileSync(p,'utf8'));
writeFileSync(dest,JSON.stringify({fourteen:json(fourteen),ram:{projection:json(projection),groups:json(groups),paths:json(paths)}}));
