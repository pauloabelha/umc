import {liftPlan} from '../../../../../src/mechanics/height-plan.js';
export function prepare({edges,liftHeight}){
  return ({b,m,reserve})=>{
    const plan=liftPlan(edges,{A:0,B:b,M:m},{liftHeight,minDrop:.005,reserve});
    return {b,m,reserve,total:plan.total,minSlack:plan.minSlack};
  }
}
