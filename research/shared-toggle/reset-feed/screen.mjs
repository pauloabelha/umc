import {trial} from './run.mjs';
const hz = Number(process.argv[2]);
const bit = process.argv[3];
const emit = async options => console.log(JSON.stringify(await trial({hz,bit,...options})));
for (const dx of [-1,0,1]) for (const dz of [-1,0,1]) {
  for (const word of ['RRSS','SRRS']) await emit({word,dx,dz});
}
for (const word of ['RS','SR']) await emit({word,cut:true});
if (bit === 'left') await emit({word:'R',x:90});
