// Independent chronological and state arithmetic audit of recorded physical events.
import {readFileSync} from 'node:fs';
const rho={0:'low',1:'high-left',2:'low',3:'high-right'};
const rows=process.argv.slice(2).map(path=>JSON.parse(readFileSync(path))).sort((a,b)=>a.initial-b.initial||a.hz-b.hz||a.control.localeCompare(b.control));
const summary=rows.map(r=>{
  const expected = k=>(r.initial+k)%4;
  const observed = r.completions.map((c,k)=>({
    word:c.word,t:c.timeBracket[1],lane:c.lane?.name,tLane:c.lane?.timeBracket[1],hold:c.observedAfter250ms,
    ordinal:k+1,expected:expected(k+1),match:c.word===expected(k+1)&&c.lane?.name===rho[expected(k)]&&c.observedAfter250ms===c.word,
    noHingeEdgeDuringHold:r.hingeEdges.every(h=>h.t<=c.timeBracket[1]||h.t>c.timeBracket[1]+.25||h.word===c.word),
  }));
  const chronological=r.returns.every((ret,i)=>{
    const events=[r.completions[i],...ret.through,ret,r.completions[i+1]?.lane,r.completions[i+1]].filter(Boolean);
    return events.every((x,j)=>!j||x.timeBracket[0]>=events[j-1].timeBracket[1]);
  });
  return {initial:r.initial,hz:r.hz,control:r.control,pass:r.pass,chronological,ballId:r.ballId,
    millisInlet:r.returns.map(x=>+((x.timeBracket[1])*1000).toFixed(3)),
    lastCompletedReturn:r.returns.length,completed:observed,firstMiss:r.fail,
    lastReturnWaypoint:r.uncompletedReturn.at(-1)?.name,last:r.last?.position};
});
console.log(JSON.stringify(summary,null,2));
