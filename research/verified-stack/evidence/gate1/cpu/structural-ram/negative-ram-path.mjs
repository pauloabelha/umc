import {readFileSync,writeFileSync,mkdirSync} from 'node:fs';
const [file,dest]=process.argv.slice(2);
mkdirSync(dest,{recursive:true});
for(const [name,mutate] of [
 ['bad-selector',x=>x.ram.paths[0].stages[0].caller++],
 ['bad-fetch-link',x=>x.ram.paths[0].start+=2],
 ['bad-nibble',x=>x.ram.paths[0].arg=1],
]){
 const x=JSON.parse(readFileSync(file,'utf8'));mutate(x);
 writeFileSync(`${dest}/${name}.json`,JSON.stringify(x));
}
