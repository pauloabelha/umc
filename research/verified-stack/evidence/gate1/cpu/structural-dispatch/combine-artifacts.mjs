// This only bundles static graph/port certificates, never execution
// receipts or source-state outputs. All components independently checked
// against the exact graph by the Lean aggregate checker.
import {readFileSync,writeFileSync} from 'node:fs';
const [halt,jump,fetch,branch,groups,arithmetic,decrement,dest]=process.argv.slice(2);
const json=p=>JSON.parse(readFileSync(p,'utf8'));
const control={halt:json(halt),jump:json(jump),fetch:json(fetch),branch:json(branch),dGroups:json(groups)};
writeFileSync(dest,JSON.stringify({control,arithmetic:json(arithmetic),decrement:json(decrement)}));
