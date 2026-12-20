import {readFileSync} from 'node:fs';
import {resolve} from 'node:path';
import {gunzipSync} from 'node:zlib';
const cases=JSON.parse(readFileSync(new URL('./cases.json',import.meta.url),'utf8'));
const read=(i)=>{
  const packed=process.argv[3]==='gz';
  const raw=readFileSync(resolve(process.argv[2],i+'.json'+(packed?'.gz':'')));
  return (packed?gunzipSync(raw):raw).toString('utf8');
};
const expectedLane=['low','high-left','low','high-right'];
const reports=cases.map((c,index)=>{
  const raw=read(index), r=JSON.parse(raw);
  const ref=new URL('../counter-sustained-return/matrix/'+c.initial+'-'+c.hz+'-intact.json.gz',import.meta.url);
  const sameNominal=c.name==='nominal'?gunzipSync(readFileSync(ref)).toString('utf8')===raw:null;
  const transitions=r.completions.map((e,i)=>{
    const prior=(c.initial+i)%4, next=(prior+1)%4;
    const matches=e.word===next&&e.lane.name===expectedLane[prior]&&e.lane.word===next&&e.observedAfter250ms===next;
    const hold=r.hingeEdges.every(h=>h.t<=e.timeBracket[1]||h.t>e.timeBracket[1]+.25||h.word===next);
    return {ordinal:i+1,t:e.timeBracket[1],word:e.word,expected:next,lane:e.lane.name,matches,hold};
  });
  const chronology=r.returns.every((ret,i)=>{
    const events=[r.completions[i],...ret.through,ret,r.completions[i+1]?.lane,r.completions[i+1]].filter(Boolean);
    return events.every((x,j)=>!j||x.timeBracket[0]>=events[j-1].timeBracket[1]);
  });
  const crests=[...r.returns.flatMap(evt=>evt.through),...r.uncompletedReturn].filter(x=>x.name==='crest4');
  const flag=c.initial===r.initial&&c.hz===r.hz&&c.control===r.control&&r.ballId==='counter-ball'&&r.pass&&
    chronology&&sameNominal!==false&&transitions.every(x=>x.hold&&x.matches);
  return {...c,index,flag,rawPass:r.pass,sameNominal,chronology,identity:r.ballId,transitions,
    reentries:r.returns.map(x=>({t:x.timeBracket[1],x_mm:x.offset[0]*1e3,y_mm:x.offset[1]*1e3,vz:x.velocity[2]})),
    fourthCrests:crests.map(e=>e.timeBracket[1]),failure:r.fail,
    missedAfter:r.uncompletedReturn.at(-1)??null,last:r.last?.position};
});
console.log(JSON.stringify(reports,null,2));
