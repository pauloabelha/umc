// Visible receipt over the actual trajectories. An inlet refusal is a request,
// not a simulated traversal. No rejected launch is silently retried.
import { RADIUS } from './catalog.mjs';

export function observedPort(a,q,vx,bed,params) {
  if(a[0]>-1.45&&q[0]<=-1.45){
    const f=(a[0]+1.45)/(a[0]-q[0]);
    const y=a[1]+f*(q[1]-a[1]),z=a[2]+f*(q[2]-a[2]);
    if(y>1.005&&y<1.36&&Math.abs(z+1.78)<.25)return 'near';
  }
  if(a[0]<3.35&&q[0]>=3.35){
    const f=(3.35-a[0])/(q[0]-a[0]);
    const y=a[1]+f*(q[1]-a[1]),z=a[2]+f*(q[2]-a[2]);
    if(Math.abs(y-(bed-params.receiverDrop+RADIUS))<=.10&&Math.abs(z)<=params.receiverWidth/2-RADIUS+.02&&vx>0)return 'far';
  }
  return null;
}

export function receipt(queued,refused,slots,time) {
  let pending=0,correct=0,failed=0;
  for(const s of slots){
    if(!s.events.length&&time-s.start<4)pending++;
    else if(s.events.length===1&&s.events[0]===s.expected&&s.firstExit-s.start<=4)correct++;
    else failed++;
  }
  return {requested:queued+refused+slots.length,queued,refused,admitted:slots.length,pending,correct,failed};
}
