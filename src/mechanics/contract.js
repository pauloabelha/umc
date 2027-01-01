/**
 * Timed open-component contracts, separate from the 3D solver.
 *
 * A local transition starts with one physical inlet event and the retained
 * state at a ready boundary. It returns a FINITE list of admissible
 * outcomes, each with a new state, zero or more timed physical emissions
 * and an explicit ready time, or an explicit failed outcome. Empty outcomes
 * mean outside the contract. Providers and handoff callbacks must be pure.
 * A continuous/infinite outcome set needs a certified enclosure, not this
 * finite enumerator. The caller provides geometry/measurement certificates.
 */
const finite=x=>Number.isFinite(x);
const vec=v=>Array.isArray(v)&&v.length===3&&v.every(finite);
export function marble(m){
 if(!m||!['B','C'].includes(m.material)||!vec(m.position)||!vec(m.velocity)||!vec(m.spin))
  throw Error('Expected material and full position/velocity/spin');
 return m;
}
export function mechanicalComponent({definition,id=definition?.id,transition}){
 // Bind to the existing UMC physical definition or recursive semantic node.
 // Do not re-declare its interface independently.
 const def=definition?.component??definition;
 const inlets=def?.inputs??Object.keys(def?.ports??{}).filter(p=>def.ports[p].direction==="input");
 const outlets=def?.outputs??Object.keys(def?.ports??{}).filter(p=>def.ports[p].direction==="output");
 if(!definition||!id||!Array.isArray(inlets)||!Array.isArray(outlets)||typeof transition!=='function')
  throw Error('Invalid component');
 if(new Set(inlets).size!==inlets.length||new Set(outlets).size!==outlets.length)
  throw Error('Duplicate ports');
 return Object.freeze({definition,id,inlets:Object.freeze([...inlets]),outlets:Object.freeze([...outlets]),step(state,event){
  if(!inlets.includes(event.port)||!finite(event.time))throw Error('Invalid arrival');
  marble(event.marble);
  const outcomes=transition(state,event);
  if(!Array.isArray(outcomes))throw Error('Expected explicit finite outcome relation');
  for(const o of outcomes){
   if(o.status==="failed"){if(typeof o.reason!=="string"||!o.reason)throw Error("Missing failure reason");continue;}
   if(o.status!==undefined&&o.status!=="ready")throw Error("Invalid outcome status");
   if(!Object.hasOwn(o,'state')||!finite(o.readyAt)||o.readyAt<event.time||!Array.isArray(o.outputs))
    throw Error('Invalid retained-state/ready contract');
   for(const e of o.outputs){
    if(!outlets.includes(e.port)||!finite(e.time)||e.time<event.time||e.time>o.readyAt)
     throw Error('Invalid emission boundary');
    marble(e.marble);
   }
  }
  return outcomes;
 }});
}
/**
 * Compose local finite relations with fixed wires. Only disjoint components
 * may have overlapping calls; same-component simultaneous/busy arrivals
 * are explicitly out of scope, not silently sorted into a preferred order.
 * Each wire is a certified, strictly time-advancing handoff adapter
 * (transport is itself a
 * component when it consumes time/energy or retains state).
 * Explicit finite event budget: running is not treated as ready.
 */
export function composeNetwork(components,wires,{maxEvents=1000,maxBranches=10000}={}){
 const map=new Map(components.map(c=>[c.id,c])),links=new Map();
 if(map.size!==components.length)throw Error('Duplicate instance');
 const key=(c,p)=>JSON.stringify([c,p]);
 for(const w of wires){
  if(!map.get(w.from.component)?.outlets.includes(w.from.port)||
    !map.get(w.to.component)?.inlets.includes(w.to.port)||typeof w.handoff!=='function')
   throw Error('Invalid physical link');
  const k=key(w.from.component,w.from.port);
  if(links.has(k))throw Error('Implicit physical fan-out');
  links.set(k,w);
 }
 return {
  run(initial,arrivals){
   const seed={state:{...initial.state},readyAt:{...initial.readyAt},
               pending:[...arrivals],outputs:[],steps:0};
   const queue=[seed],result=[];
   let branches=1;
   while(queue.length){
    const r=queue.pop();
    if(!r.pending.length){result.push({...r,outputs:r.outputs.slice().sort((a,b)=>a.time-b.time),status:'ready',readyTime:Math.max(...Object.values(r.readyAt),0)});continue;}
    if(r.steps>=maxEvents){result.push({...r,status:'running'});continue;}
    const [e,...rest]=[...r.pending].sort((a,b)=>a.time-b.time);
    const c=map.get(e.component);
    if(!c)throw Error('Unknown component '+e.component);
    if(!Object.hasOwn(r.state,e.component)||!finite(r.readyAt[e.component]))
     throw Error('Missing retained state or readiness');
    if(e.time<r.readyAt[e.component]||rest.some(x=>x.component===e.component&&x.time===e.time)){
     result.push({...r,status:'unsupported-overlap'});continue;
    }
    const variants=c.step(r.state[c.id],e);
    if(!variants.length){result.push({...r,status:'inadmissible'});continue;}
    for(const v of variants){
     if(++branches>maxBranches)throw Error('Finite relation exploration budget exceeded');
     if(v.status==='failed'){result.push({...r,status:'failed',failure:v});continue;}
     const next={state:{...r.state,[c.id]:v.state},readyAt:{...r.readyAt,[c.id]:v.readyAt},
                 pending:[...rest],outputs:[...r.outputs],steps:r.steps+1};
     for(const out of v.outputs){
      const w=links.get(key(c.id,out.port));
      if(!w){next.outputs.push({...out,component:c.id});continue;}
      const handoff=w.handoff(out);
      if(!handoff||handoff.time<=out.time||!finite(handoff.time))throw Error('Invalid handoff');
      marble(handoff.marble);
      next.pending.push({...handoff,component:w.to.component,port:w.to.port});
     }
     queue.push(next);
    }
   }
   return result;
  }
 };
}

/** Use an existing recursive Assembly's children/wires, not a second
 * topology. Boundary aliases share world coordinates; internal handoffs
 * must come from certified wire adapters. A partially supported relation
 * is reported as such: no filtering out non-ready branches.
 */
export function bindAssembly(root, bindings, handoffFor, options){
 const children=new Map(root.children.map(c=>[c.id,c]));
 const bound=root.children.map(c=>{
  const b=bindings.get(c.id);
  if(!b||b.definition!==c)throw Error('No binding for '+c.id);
  return b;
 });
 const entry=new Map(),exit=new Map(),wires=[];
 const split=key=>{const i=key.lastIndexOf('.');return {component:key.slice(0,i),port:key.slice(i+1)};};
 for(const w of root.wires){
  const from=split(w.from),to=split(w.to);
  if(from.component===root.id){entry.set(from.port,to);continue;}
  if(to.component===root.id){exit.set(w.from,to.port);continue;}
  if(!children.has(from.component)||!children.has(to.component))throw Error('Unknown child');
  wires.push({from,to,handoff:handoffFor(w)});
 }
 const net=composeNetwork(bound,wires,options);
 return mechanicalComponent({definition:root,transition(P,event){
  const first=entry.get(event.port);
  if(!first)throw Error('Unbound physical inlet');
  const runs=net.run(P,[{...event,...first}]);
  if(runs.some(r=>!['ready','failed'].includes(r.status)))throw Error('Incomplete mechanical relation: '+runs.map(r=>r.status).join(','));
  return runs.map(r=>r.status==='failed'?r.failure:({state:{state:r.state,readyAt:r.readyAt},readyAt:Math.max(event.time,r.readyTime),
    outputs:r.outputs.map(({component,port,time,marble})=>{
      const alias=exit.get(component+'.'+port);
      if(!alias)throw Error('Unbound physical outlet');
      return {port:alias,time,marble};
    })}));
 }});
}
