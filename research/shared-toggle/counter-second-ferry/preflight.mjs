import {readFileSync} from 'node:fs';
import {check} from './tandem.mjs';
const rows=JSON.parse(readFileSync(new URL('../counter-ferry-feed/receipt.json',import.meta.url)));
const result=check(rows.filter(x=>x.control==='intact'));
console.log(JSON.stringify(result,null,2));
if(!result.pass)process.exitCode=1;
