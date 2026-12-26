// One immutable room template + dense instance IDs + real inter-room route
// indices. Local routes use negative z; the global route lanes use positive
// z; separated socket x coordinates prevent a hidden shared shaft.
// All geometry is conditional centreline placement; stock adapters open.
import {compactTopPlan} from './compact-top-plan.mjs';
import {elaborateRoom} from './room-topology.mjs';
export function hierarchicalVTechLayout(cpu){
 const room=elaborateRoom(),outer=compactTopPlan(cpu),n=outer.n,stride=room.bounds[0]+8;
 const extraBase=n*stride+8,oldBase=24*n;
 const socketNames=['S.external','L.external','0.external','1.external','Lexit.external'];
 function xOf(oldX){
  if(oldX<oldBase){const instance=Math.floor(oldX/24),offset=oldX%24,port=offset/4;
   if(!Number.isInteger(port)||port<0||port>=5)throw Error('Invalid external room socket');
   return instance*stride+room.ports.get(socketNames[port])[0];
  }
  return extraBase+oldX-oldBase;
 }
 const srcX=outer.srcX.map(xOf),dstX=outer.dstX.map(xOf);let maxSpan=0;
 for(let i=0;i<srcX.length;i++)maxSpan=Math.max(maxSpan,Math.abs(srcX[i]-dstX[i]));
 const depth=4*outer.routeN,H=2*depth+maxSpan+8;
 const global={...outer,srcX,dstX,bounds:[extraBase+outer.bounds[0]-oldBase,H+1,depth+1],portX:t=>xOf(outer.portX(t))};
 return {room,stride,global,roomCount:n,nativeLeaves:7*n,localMergeCount:5*n,localTransportRuns:room.routes.length*n,globalMergeCount:outer.mergerCount,globalTransportRuns:outer.routeN,stockFit:false,
 roomOrigin:id=>{if(!Number.isInteger(id)||id<0||id>=n)throw Error('Invalid room');return[id*stride,0,0];},
 worldPoint(id,[x,y,z]){if(!Number.isInteger(id)||id<0||id>=n)throw Error('Invalid room');return[id*stride+x,y,z===0?0:-z];},
 roomSocket(id,which){return this.worldPoint(id,room.ports.get(socketNames[which]));},
 globalBounds:{x:[0,global.bounds[0]-1],y:[0,Math.max(H,room.bounds[1]-1)],z:[-(room.bounds[2]-1),depth]}};
}
