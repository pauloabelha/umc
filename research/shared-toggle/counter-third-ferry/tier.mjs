import {check,first,second,plate} from '../counter-second-ferry-wide/tandem.mjs';
export {first,second,plate};
export const shift=second.map((x,i)=>x-first[i]);
export const third=second.map((x,i)=>x+shift[i]);
export const thirdPlate={...plate, position:shift};
export function thirdCheck(arrivals) {
  const prior=check(arrivals.map(a=>({...a,crest:a.secondCrest})));
  const addX=xs=>xs.map(x=>x+shift[0]);
  const thirdX=addX(prior.twoX), thirdPlateX=addX(prior.pX);
  const olderLeft=Math.min(prior.oneX[0],prior.pX[0],-1.26010);
  const nonadjacent=olderLeft-Math.max(thirdX[1],thirdPlateX[1]);
  return {prior,shift,third,thirdX,thirdPlateX,nonadjacent,
    projectedWorld:prior.projected.map(a=>({...a,z:a.z.map(z=>z+shift[2])})),
    pass:prior.pass&&nonadjacent>.00002};
}
