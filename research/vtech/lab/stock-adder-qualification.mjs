// Derive the qualification ledger from the executed, immutable assembly.
// A model plan's claimed stockFit field is deliberately not consulted.
import {BoundAssembly} from './bound-assembly.mjs';
import {family,auditStockConnections} from './stock-connector-contract.mjs';

const required = Object.freeze({
 'unknown-toggle':['manufacturer part identity','alternation in both retained states','measured port frames','mount and clearance'],
 'M03':['measured capture region for both approaches','measured port frames','mount and clearance'],
 'T10':['measured M03 seat and rail outlet','rolling clearance','mount and clearance'],
 'M09':['measured inlet/outlet and wheel rise','repeated capture and release','mount and clearance'],
 'rail-model':['measured connector and channel section','rolling clearance','mount and clearance'],
 'B01':['measured rail seats','rolling clearance','mount and clearance'],
 'B02':['measured seat pitch and retention','mount and clearance'],
 'unknown':['part identification','measured port frames','mount and clearance']
});

export function stockAdderQualification(assembly) {
 if(!(assembly instanceof BoundAssembly))throw Error('Qualification requires executed BoundAssembly');
 const manifest=assembly.manifest;
 const connection=auditStockConnections(manifest);
 const groups=new Map();
 for(const p of manifest.parts){
  const f=family(p);
  const g=groups.get(f)??{family:f,partIds:[],unresolved:[...required[f]]};
  g.partIds.push(p.id);groups.set(f,g);
 }
 const connectedModel=manifest.parts.length>0&&manifest.wires.length>0;
 return {
  connectedModel,modelParts:manifest.parts.length,modelMates:connection.total,
  families:[...groups.values()],
  openConnectionFamilies:connection.edges.filter(e=>e.status!=='illustrated-family'),
  openAssemblyChecks:['stock connector dimensions and mating','support and structural retention','whole-assembly swept rolling clearance','external input cradle and halt catcher','repeated physical execution'],
  stockFitCertified:false,
  physicalTrials:0,
  scope:'Model evidence only: source illustrations are not measurements or physical observations.'
 };
}
