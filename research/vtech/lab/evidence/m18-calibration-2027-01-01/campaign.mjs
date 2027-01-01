import {createM18, broadMouthSettings, DT, inTray, pitch} from './dynamics.mjs';
const material = {B:'ordinary', C:'metal'};
const resting = s => Math.abs(s.angle)<0.05 && Math.abs(s.angularVelocity)<0.15;
const read = s => ({tick:s.tick, angle:s.angle, omega:s.angularVelocity});
const delay = s => Math.round(s/DT);
async function trial(order,offset,gap,split) {
  const sim=await createM18(broadMouthSettings);
  try {
    for (let pair=0;pair<4;pair++) {
      const base=sim.tick, ids=sim.balls.length;
      sim.drop(material[order[0]],offset);
      const input1=sim.balls.at(-1);
      for(let k=0;k<delay(gap);k++)sim.step();
      const first=sim.balls.at(-1);
      const held=!first.exit && inTray(first.position) && resting(sim);
      const row={order,offset,gap,split,pair,base,input1,first,held,firstPose:read(sim)};
      if(!held){console.log(JSON.stringify({...row,outcome:'first not retained'}));break;}
      sim.drop(material[order[1]],-offset);
      row.input2=sim.balls.at(-1);
      row.secondAdmission=sim.tick;
      let ready=null, run=0, both=null;
      for(let k=0;k<delay(3);k++) {
        sim.step();
        const pair=sim.balls.slice(ids);
        if(pair.every(b=>b.exit?.correct)){
          both??=sim.tick;
          run=resting(sim)?run+1:0;
          if(run>=delay(0.1))ready??=sim.tick;
        }
      }
      row.pairOutputs=sim.balls.slice(ids).map(b=>({type:b.type,exit:b.exit,position:b.position,physical:b.physical}));
      row.both=both; row.ready=ready; row.finalPose=read(sim);
      row.outcome=both===null?'not both released':ready===null||!resting(sim)?'not rearmed':'pass';
      console.log(JSON.stringify(row));
      if(row.outcome!=='pass')break;
      sim.clearExited();
    }
  } finally {sim.dispose();}
}
for(const order of ['BC','CB'])
 for(const offset of [-0.025,0,0.025])
  for(const gap of [1.375,1.625,2])
   await trial(order,offset,gap,offset!==0&&gap!==1.625?'development':'holdout');
for(const order of ['BB','CC'])await trial(order,0,1.625,'same-type probe');
