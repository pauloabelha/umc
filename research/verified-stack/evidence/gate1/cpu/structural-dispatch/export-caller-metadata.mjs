import {makeMarbly8} from './marbly8.mjs';
import {appendMarbly8RAM} from './append-ram.mjs';
import {readFileSync,writeFileSync} from 'node:fs';
import assert from 'node:assert/strict';
const reg=JSON.parse(readFileSync(new URL('./register-cell.json',import.meta.url),'utf8'));
const cpu=makeMarbly8(reg,{appendRAM:appendMarbly8RAM}),original=JSON.parse(readFileSync(process.argv[2],'utf8'));
assert.deepEqual(Array.from(cpu.wire),original.wire);assert.deepEqual(cpu.entries,original.entries);
if(!cpu.callerMetadata)throw Error('Apply caller-metadata.patch to expose observational construction metadata');
writeFileSync(process.argv[3],JSON.stringify(cpu.callerMetadata));
