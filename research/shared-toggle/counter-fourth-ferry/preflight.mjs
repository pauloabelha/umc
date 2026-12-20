import {readFileSync} from 'node:fs';
import {fourthCheck} from './tier.mjs';
const rows=JSON.parse(readFileSync(new URL('../counter-third-ferry/receipt.json',import.meta.url)));
const result=fourthCheck(rows.filter(x=>x.control==='intact'));
console.log(JSON.stringify(result,null,2));
if(!result.pass)process.exitCode=1;
