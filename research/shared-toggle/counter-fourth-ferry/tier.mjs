import {check} from '../counter-second-ferry-wide/tandem.mjs';
import {first,second,third,shift,plate,thirdPlate} from '../counter-third-ferry/tier.mjs';
export {first,second,third,plate,thirdPlate};
export const fourth=third.map((x,i)=>x+shift[i]);
const shift2=shift.map(x=>2*x);
export const fourthPlate={...plate,position:shift2};
export function fourthCheck(arrivals) {
  const prior=check(arrivals.map(a=>({...a,crest:a.thirdCrest})));
  const addX=xs=>xs.map(x=>x+shift2[0]);
  const fourthX=addX(prior.twoX), plateX=addX(prior.pX);
  const oldEnds=[prior.oneX[0],prior.pX[0],prior.twoX[0],prior.pX[0]+shift[0],-1.26010];
  const nonadjacent=Math.min(...oldEnds)-Math.max(fourthX[1],plateX[1]);
  return {prior,shift2,fourth,fourthX,plateX,nonadjacent,
    projectedWorld:prior.projected.map(a=>({...a,z:a.z.map(z=>z+shift2[2])})),
    pass:prior.pass&&nonadjacent>.00002};
}
