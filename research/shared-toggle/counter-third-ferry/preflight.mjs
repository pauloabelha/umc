import {readFileSync} from 'node:fs';
import {thirdCheck} from './tier.mjs';
const rows=JSON.parse(readFileSync(new URL('../counter-second-ferry-wide/receipt.json',import.meta.url)));
const result=thirdCheck(rows.filter(x=>x.control==='intact'));
console.log(JSON.stringify(result,null,2));
if(!result.pass)process.exitCode=1;
