// Manufacturer-illustrated connection families, deliberately narrower than
// exact model port-frame mating. This is evidence of an assembly pattern,
// NOT a claim of measured fit, structural loading or rolling reliability.
const S100='5036 Adventure S100 build guide, PDF pp2,4 (steps 1-4 through 1-6)';
const XL100='Ultimate XL100E build guide, PDF pp2–3,6 (steps 1-1 through 1-4, 2-10)';
export const sourceEvidence=Object.freeze({S100,XL100});
export function family(p){
 if(p.name==='TGate')return 'unknown-toggle';
 if(p.name==='B01 Straight support — model')return 'B01';
 if(p.name==='B02 Support — model')return 'B02';
 if(p.name.startsWith('M03'))return 'M03';
 if(p.name.startsWith('T10'))return 'T10';
 if(p.name==='FerryElevator')return 'M09';
 if(['StraightTrack','Curve90','Ramp'].includes(p.name))return 'rail-model';
 return 'unknown';
}
export function connectionEvidence(a,aport,b,bport){
 const f=family(a),g=family(b),base={from:a.id+'/'+aport,to:b.id+'/'+bport,types:[f,g]};
 if(f==='unknown-toggle'||g==='unknown-toggle')return {...base,status:'unidentified-component',reason:'No stock part ID or connector contract for the toggle.'};
 if(f==='M03'&&g==='T10'&&aport==='out'&&bport==='in')return {...base,status:'illustrated-family',source:S100,reason:'Vertical collector stack illustrated; actual snap dimensions unmeasured.'};
 if(g==='M03'||f==='M03')return {...base,status:'capture-not-demonstrated',reason:'No documented horizontal inlet connector on the funnel lip.'};
 if(f==='rail-model'&&g==='rail-model')return {...base,status:'requires-junction-evidence',reason:'Manual track runs alternate rails with B01/B02/B03 blocks; direct rail-end mating not demonstrated.'};
 if((f==='rail-model'&&g==='B01')||(f==='B01'&&g==='rail-model'))return {...base,status:'illustrated-family',source:XL100,reason:'Rail to B01 channel-block connection illustrated; exact model dimensions unmeasured.'};
 if((f==='T10'&&g==='rail-model')||(f==='rail-model'&&g==='M09')||(f==='M09'&&g==='rail-model'))return {...base,status:'illustrated-family',source:f==='T10'?S100:XL100,reason:'Part family adjacency illustrated; precise connector, pitch and orientation are not measured.'};
 return {...base,status:'unverified-family',reason:'No exact illustrated pairing identified.'};
}
export function auditStockConnections(manifest){
 const parts=new Map(manifest.parts.map(p=>[p.id,p]));
 const edges=manifest.wires.map(w=>connectionEvidence(parts.get(w.from.component),w.from.port,parts.get(w.to.component),w.to.port));
 const byStatus={};for(const e of edges)byStatus[e.status]=(byStatus[e.status]??0)+1;
 return {total:edges.length,byStatus,edges,sourcePatternOnly:edges.every(e=>e.status==='illustrated-family'),stockFitCertified:false,structuralSupportCertified:false,
  note:'Exact model frame mating is necessary but not sufficient. Source pattern coverage is not stock fit.'};
}
