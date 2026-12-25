// The static assembly boundary. This is a fail-closed inventory/qualification
// gate, not a new physical model or a renderer-specific success condition.
import {hierarchicalVTechLayout} from './hierarchical-vtech-layout.mjs';
const obligations=Object.freeze([
 {id:'barrel',part:'M-18',reference:'USEFUL-ITEMS.md; 5296 build p4',open:'Load table, complete release, reset, ports'},
 {id:'sorter',part:'M-56',reference:'5716 build pp3,21',open:'Two reusable captured outputs, stock fit and ports'},
 {id:'lever',part:null,reference:'STOCK.md: green lever in a pit',open:'Stock part ID, dimensions, retention, both material transitions and ports'},
 {id:'lift',part:'M-09',reference:'Ultimate XL100E build guide p2, steps 2-2 and 3-21',open:'Rise, pickup/discharge geometry, arrival phase, compatible repeated handoffs'},
 {id:'ramp',part:'T-08 / T-06 candidates',reference:'catalog.mjs',open:'Certified finite-width route realization, all slopes and stock connectors'},
 {id:'merge',part:null,reference:'vtech-layout.mjs passive collector',open:'Physical merge realizing the exact two-inlet/one-outlet contract'},
 {id:'support',part:'B-01/B-02/B-03/B-05/P-01 candidates',reference:'catalog.mjs',open:'Non-overlap, stable supports, clearance and base connection for every part'},
 {id:'room',part:null,reference:'OneBarrelNetwork.lean',open:'Seven-site stock port fitting, five directed boundary adapters, internal helper routing'}
].map(Object.freeze));
export function stockAssemblyGate(cpu){
 const h=hierarchicalVTechLayout(cpu),p=h.global,sites=p.n;
 // A routed connection needs a powered ascent; its stock-part count is
 // unknown until measured rise and an actual handoff composition exist.
 const counts={idealSwitches:sites,nativeLeaves:7*sites,barrelSites:sites,sorterSites:3*sites,leverSites:3*sites,passiveMerges:p.mergerCount,transportConnections:p.routeN,poweredAscentSegments:p.routeN+h.localTransportRuns,localPassiveMerges:h.localMergeCount,localTransportRuns:h.localTransportRuns,stockLiftPieces:null,fittedStockParts:null};
 return {schema:'umc-vtech-geom-gate-v1',counts,centrelineBounds:h.globalBounds,physicalReady:false,staticStockFitReady:false,obligations};
}
