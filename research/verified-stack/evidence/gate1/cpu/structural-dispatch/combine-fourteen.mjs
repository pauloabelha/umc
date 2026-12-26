import {readFileSync,writeFileSync} from 'node:fs';
const [six,groups,plans,dest]=process.argv.slice(2);
const json=p=>JSON.parse(readFileSync(p,'utf8'));
writeFileSync(dest,JSON.stringify({arithmeticControl:json(six),move:{groups:json(groups),plans:json(plans)}}));
