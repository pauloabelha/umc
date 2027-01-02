// Counterfactual boundary replay, not a continuous machine proof. Reuse
// the exact child installation and independently vary only location/spin.
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {gunzipSync} from 'node:zlib';
import {initPhysics,DT} from '../../m56/physics.mjs';
import {createWorld,admit,advance} from '../../booklet/shared-physics/components.mjs';
import {placeRoom,add,sub} from '../../booklet/connected/placement.mjs';
import {xyz} from '../../booklet/shared-physics/sorter.mjs';

const originFor=id=>id.startsWith('B/')?[8,-.30,0]:[0,0,0];
const boundary=process.argv.includes('--merge2')?'merge2.out':'merge3.out';
const specimens=[];
for(const word of ['0100','0001']){
  const report=JSON.parse(gunzipSync(readFileSync(new URL('diagnostic-'+word+'.json.gz',import.meta.url))));
  for(const room of word==='0100'?['B/X','A/X']:['A/X']){
    const route=room.startsWith('B')?/^B-return-13\.out$/:/^M-return-1[56]\.out$/;
    // On the first return to this RF, select the immediately following merge3 crossing.
    const i=report.events.findIndex(e=>e.kind==='route'&&route.test(e.port)&&(!room.startsWith('A')||e.position[0]>-.50));
    assert(i>=0);
    const event=report.events.slice(i+1).find(e=>e.port===room+'/'+boundary);
    const later=report.events.slice(i+1).find(e=>e.port===room+'/merge3.out');
    const sample=report.diagnostic.find(e=>e.room===room&&e.tick===later.tick);
    assert(sample);
    const origin=originFor(room);
    specimens.push({id:word+':'+room,position:sub(event.position,origin),velocity:event.velocity,spin:event.spin,atFollowingMerge3:{held:sample.held,helper:sample.helper,angle:sample.angle,phase:sample.phase,tick:sample.tick}});
  }
}

async function replay(sample,origin,pose,spinMode){
  const world=createWorld();
  try{
    const room=await placeRoom(world,'R',pose,origin);
    const {position,velocity}=room.release('helper');
    const helper={...admit(world,'B',position,velocity),position};
    const balls=[helper],events=[];
    let tick=0, control;
    function step(){
      tick++;room.station.transport.advance(tick*DT);
      advance(world,balls,room.station.sorters);
      for(const b of balls){
        const next=xyz(b.body);
        room.station.sample(room.localCells(b.position),room.localCells(next),b.body.linvel(),tick,port=>{
          if(port)events.push({port,tick,material:b.material,position:sub(next,origin),velocity:Object.values(b.body.linvel())});
        });
        b.position=next;
      }
    }
    for(let i=0;i<1440;i++)step();
    const held=room.station.b.held(room.localCells(helper.position));
    const actualHelper={position:sub(helper.position,origin),angle:room.station.b.angle(),settled:room.station.isSettled()};
    assert(held&&actualHelper.settled);
    const p=add(sample.position,origin);
    control={...admit(world,'C',p,sample.velocity),position:p};
    const [x,y,z]=spinMode==='recorded'?sample.spin:[0,0,0];
    control.body.setAngvel({x,y,z},true);balls.push(control);
    const end=tick+Math.round(4/DT);
    while(tick<end){
      step();
      if(events.some(e=>e.material==='C'&&['B.out','D.left','D.right','S0.control','S1.control'].includes(e.port)))break;
      if(control.position[1]<origin[1]-2)break;
    }
    const outcome=events.find(e=>e.material==='C'&&['B.out','D.left','D.right','S0.control','S1.control'].includes(e.port))?.port??(control.position[1]<origin[1]-2?'escaped':'time limit');
    return {sample:sample.id,origin,pose,spinMode,held,actualHelper,outcome,tick,events,final:sub(control.position,origin)};
  } finally {world.free()}
}
await initPhysics();
const rows=[];
for(const sample of specimens)for(const origin of [[0,0,0],[0,-.30,0],[8,0,0],[8,-.30,0]])for(const pose of [0,1])for(const spinMode of ['recorded','zero']){
  rows.push(await replay(sample,origin,pose,spinMode));
}
console.log(JSON.stringify({boundary,specimens,rows},null,2));
