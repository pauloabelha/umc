import assert from 'node:assert/strict';
import {cpSync,mkdtempSync,readFileSync,rmSync,writeFileSync} from 'node:fs';
import {join} from 'node:path';
import {tmpdir} from 'node:os';
import {fileURLToPath} from 'node:url';
import {spawnSync} from 'node:child_process';

const root=fileURLToPath(new URL('../',import.meta.url));
const mutants=[
  {name:'branch on the new bit',file:'src/components/toggle-line-switch.js',
    from:"state ? 'one' : 'zero'",to:"!state ? 'one' : 'zero'",
    test:'tests/semantic/components.test.js',witness:'Toggle line / toggle switch:'},
  {name:'silently repair the cut',file:'src/machine/paired-toggle-switches.js',
    from:'.filter(([from]) => from !== disconnectFrom)',to:'',
    test:'tests/semantic/composition.test.js',witness:'cut A:'},
  {name:'resolve event ties newest first',file:'src/simulator/event-queue.js',
    from:'a.sequence < b.sequence',to:'a.sequence > b.sequence',
    test:'tests/semantic/scheduler.test.js',witness:'heap agrees'},
  {name:'keep the previous cell at an exact boundary',file:'src/lattice-layout.js',
    from:'boundary<=time',to:'boundary<time',
    test:'tests/cell-execution.test.js',witness:'A positive timed passage'},
  {name:'let a component impersonate its neighbor',file:'src/backends/semantic.js',
    from:"{...result,mode:'semantic',component:instance.id,input,duration}",
    to:"{mode:'semantic',component:instance.id,input,duration,...result}",
    test:'tests/semantic/passage-contract.test.js',witness:'one passage owns'}
];
const tmp=mkdtempSync(join(tmpdir(),'umc-semantic-mutants-'));
const run=test=>spawnSync(process.execPath,['--test',test],{cwd:tmp,encoding:'utf8',timeout:20000});
try {
  for(const dir of ['src','tests']) cpSync(join(root,dir),join(tmp,dir),{recursive:true});
  writeFileSync(join(tmp,'package.json'),'{"type":"module"}\n');
  for(const m of mutants) {
    const clean=run(m.test);
    assert.equal(clean.status,0,clean.stdout+clean.stderr);
    const path=join(tmp,m.file), pristine=readFileSync(path,'utf8');
    assert.equal(pristine.split(m.from).length,2,`Mutation target changed: ${m.name}`);
    writeFileSync(path,pristine.replace(m.from,m.to));
    const result=run(m.test);
    writeFileSync(path,pristine);
    assert.equal(result.status,1,`Expected a failing assertion: ${m.name}\n${result.stdout}`);
    assert.match(result.stdout,/AssertionError/,`Not an assertion failure: ${m.name}`);
    assert.ok(result.stdout.includes(m.witness),`Missing expected witness for ${m.name}`);
    console.log(`caught: ${m.name}`);
  }
} finally {rmSync(tmp,{recursive:true,force:true});}
