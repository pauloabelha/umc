import {buildRF} from './board.mjs';
const params=JSON.parse(process.argv[2]??'{}');
const {word=0,requests=['READ'],...options}=params;
const rig=await buildRF(word,options);
function call(type,inlet){
  rig.drop(type,inlet);
  const max=960*(options.timeout??800)+4;
  for(let i=0;i<max&&rig.status==='running';i++){
    rig.step();
    if(i%48000===47999)console.error('progress',inlet,i,rig.events.at(-1)?.port,rig.snapshot().word);
  }
  const row=rig.history.at(-1);
  console.log(JSON.stringify({params,inlet,row}));
}
try{
  call('B','helper');
  for(const inlet of requests){if(!rig.canDrop('C',inlet))break;call('C',inlet);}
}finally{rig.dispose()}
