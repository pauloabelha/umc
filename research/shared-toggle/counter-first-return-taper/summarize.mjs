import {readFileSync} from 'node:fs';
const rows=JSON.parse(readFileSync(process.argv[2],'utf8'));
const limbs=['crossings','terminal','crest','secondIn','secondCrest','thirdIn','thirdCrest','fourthIn','fourthCrest'];
const baseline=JSON.parse(readFileSync(new URL('../counter-fourth-ferry/receipt.json',import.meta.url))).filter(r=>r.control==='intact');
const results=rows.map(r=>{
  const b=baseline.find(x=>x.initial===r.initial&&x.hz===r.hz);
  const order=[r.fourthCrest,...Object.values(r.waypoints),r.again,r.laneAgain,r.exitAgain].filter(Boolean);
  const chronological=order.every((x,i)=>i===0||x.timeBracket[0]>=order[i-1].timeBracket[1]);
  const hit=r.again;
  const lastGrounded=r.routeTrace.find(x=>x[2]<.108)??null;
  return {start:r.initial,hz:r.hz,control:r.control,pass:r.pass,chronological,
    exactPrefix:limbs.every(k=>JSON.stringify(b[k])===JSON.stringify(r[k])),prefixPass:r.prefixPass,
    fourthS:r.fourthCrest?.timeBracket[1],readerS:hit?.timeBracket[1],
    readerXYZmm:hit?.offset.map(x=>x*1000),readerV:hit?.velocity,
    looseReader:r.missReader,secondLane:r.laneAgain?.name,secondExitS:r.exitAgain?.timeBracket[1],
    firstWord:r.fourthCrest?.state,secondWord:r.exitAgain?.state,heldWord:r.nextHold,
    furthestWaypoint:Object.keys(r.waypoints).at(-1),firstFallen:lastGrounded,last:r.last};
});
console.log(JSON.stringify(results,null,2));
