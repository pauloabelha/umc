import {Component} from '../../../../src/component.js';
import {playback, portFields} from './controls.mjs';
import {wiringLayout} from './rf-layout.mjs';
import {rfState, rfRows, rfExchange, emissions, overlapWitness} from './rf-model.mjs';
export {rfLessons, rfById, rfState, rfRows} from './rf-model.mjs';

const ns='http://www.w3.org/2000/svg';
function svgEl(name,attrs={},text) {
  const n=document.createElementNS(ns,name);
  for(const [k,v] of Object.entries(attrs)) n.setAttribute(k,v);
  if(text!==undefined)n.textContent=text;
  return n;
}
function makeMap(node) {
  const {height, boxes,pins,edges}=wiringLayout(node);
  const svg=svgEl('svg',{viewBox:'0 0 506 '+height,role:'img','aria-label':node.kind+' wiring from the booklet',class:'rf-map'});
  const defs=svgEl('defs'), marker=svgEl('marker',{id:'rf-arrow',viewBox:'0 0 8 8',refX:7,refY:4,markerWidth:5,markerHeight:5,orient:'auto'});
  marker.append(svgEl('path',{d:'M0 0L8 4L0 8Z',fill:'context-stroke'}));defs.append(marker);svg.append(defs);
  const paths=new Map(), values=new Map();
  for(const part of node.children) {
    const child = Component.describe(part);
    const [x,y,w,h]=boxes[child.id];
    const g=svgEl('g',{'data-component':child.id});
    g.append(svgEl('rect',{x,y,width:w,height:h,rx:5,class:child.composite?'composite':'leaf'}));
    g.append(svgEl('text',{x:x+w/2,y:y+16,'text-anchor':'middle',class:'rf-label'},child.id+' · '+(child.presentation?.shortName ?? child.kind)));
    const v=svgEl('text',{x:x+w/2,y:y+h-7,'text-anchor':'middle',class:'rf-value'});g.append(v);values.set(child.id,v);svg.append(g);
  }
  for(const edge of edges) {
    const path=svgEl('polyline',{points:edge.points.map(p=>p.join(',')).join(' '),class:'rf-wire','marker-end':'url(#rf-arrow)','data-from':edge.from,'data-to':edge.to});
    svg.append(path);paths.set(edge.from,path);
  }
  for(const [socket,[x,y]] of Object.entries(pins)){
    const [id,port]=socket.split('.'), b=boxes[id];
    let dx=0,dy=-6,anchor='middle';
    if(b){
      if(x===b[0]){dx=5;dy=4;anchor='start';}
      else if(x===b[0]+b[2]){dx=-5;dy=4;anchor='end';}
      else if(y===b[1]+b[3]){dy=-5;}
    } else {dx=id===node.id&&node.inputs.includes(port)?-5:5;dy=4;anchor=dx<0?'end':'start';}
    svg.append(svgEl('circle',{cx:x,cy:y,r:2,class:'rf-port'}),svgEl('text',{x:x+dx,y:y+dy,'text-anchor':anchor,class:'rf-socket'},port));
  }
  return {svg, show(s, active){
    for(const [from,el] of paths)el.classList.toggle('active',active.has(from));
    for(const [id,el] of values)el.textContent=s.children[id]??'';
  }};
}
function table(spec, rows){
  const t=document.createElement('table');t.className='rf-table';
  const header=t.createTHead().insertRow();
  for(const name of ['Inlets','State before','State after','Outlets']){const th=document.createElement('th');th.textContent=name;header.append(th);}
  const body=t.createTBody();
  for(const [inlet,before,after,out]of rows){const tr=body.insertRow();for(const v of [inlet+': '+(spec.request??'M'),before,after,out])tr.insertCell().textContent=v;}
  return t;
}
// Both views observe the same nested interpreter. UMC projects public
// component contacts; VTech semantics exposes individual leaf contacts.
export function mountRF(host,component,spec,mode){
  const node = Component.describe(component);
  const wrap=document.createElement('section');wrap.className='rf-reader';
  const barHost=document.createElement('div'), status=document.createElement('output');
  status.className='rf-status';status.setAttribute('aria-live','polite');
  const state=document.createElement('div');state.className='rf-state';
  const model=makeMap(node);
  const note=document.createElement('p');note.className='caption';note.textContent='Dashed wires: height not assigned. '+(node.probe.request?'Control marble '+node.probe.request+'. ': '')+'One request at a time.';
  const details=document.createElement('details');details.className='observations';
  const sum=document.createElement('summary');sum.textContent='Run details';const log=document.createElement('ol');details.append(sum,log);
  const contract=document.createElement('details');const ct=document.createElement('summary');ct.textContent='Transition table';contract.append(ct,table(spec,spec.rows ?? rfRows(spec)));
  wrap.append(state,model.svg,status,barHost,note,details,contract);host.replaceChildren(wrap);
  const rootEdges=new Set(node.wires.map(w=>w.from));
  let run, pending, timer, rounds, ids=0, exit, active, failure;
  function reset(){
    halt();run=component.semantic();pending=false;rounds=0;exit=[];active=new Set();failure=null;log.replaceChildren();show();
  }
  function halt(){clearTimeout(timer);timer=null;}
  const bar=playback(barHost,{fields:portFields(component).filter(field => !node.probe.request||field.id === 'inlet'),
    speed:{value:5,values:[1,2,5,10]},
    run:play,resume:play,pause:()=>{halt();show();}, reset,step:()=>{halt();advance();},
    extra:[{id:'finish',label:'Finish',invoke:()=>{halt();if(!pending)advance();for(let i=0;pending&&i<2048;i++)advance();}}]});
  function show(){
    const s=rfState(component,run.state);
    state.textContent=node.presentation.valueLabel+' '+s.value+(node.presentation.showPoses===false?'':'  ·  poses '+s.poses);
    status.textContent=failure??(pending?'In flight':exit.length?'Outlet '+exit.join(', ')+' · Ready':'Ready');
    wrap.dataset.ready=String(!pending&&!failure);wrap.dataset.value=s.value;wrap.dataset.poses=s.poses;wrap.dataset.exit=exit.join(', ');
    wrap.dataset.rounds=String(rounds);model.show(s,active);
    bar.update({phase:failure?'failed':timer?'running':pending?'paused':'ready'});
  }
  function advance(){
    if(failure)return;
    const start=!pending;
    if(start){rounds=0;exit=[];log.replaceChildren();}
    try{
      const arrival=start?{[bar.values.inlet]:[{id:'caller-'+(++ids),material:node.probe.request??bar.values.material}]}:{};
      const r=run.step(arrival);rounds++;pending=!r.ready;
      const direct=r.paths.filter(p=>rootEdges.has(p.from));
      // Logical connections and actual leaf events are kept distinct.
      if(direct.length)active=new Set(direct.map(p=>p.from));
      const lines=mode==='umc'?direct.map(p=>p.from+' → '+p.to):r.events.map(e=>e.token.material+' · '+e.id+'.'+e.input+' → '+(e.output??'held'));
      for(const line of lines){const li=document.createElement('li');li.textContent=line;log.append(li);}
      exit.push(...emissions(r.outputs));
      if(!pending)halt();
      if(rounds>2048){failure='Round limit reached';halt();}
    }catch(e){failure=e.message;halt();}
    show();
  }
  function play(){halt();timer=setTimeout(play,800/Number(bar.speed));advance();}
  if(spec.orders){
    const exchange=document.createElement('details');const title=document.createElement('summary');title.textContent='Compare request order (Abelian test)';exchange.append(title);
    const button=document.createElement('button');button.textContent='Compare from '+spec.poses[0];const result=document.createElement('div');exchange.append(button,result);
    button.onclick=()=>{
      result.replaceChildren();
      for (const {orders, exits, poses} of rfExchange(spec)) {
        const p = document.createElement('p');
        p.textContent = orders.join(' → ') + '  |  ' + exits.join(', ') + '  |  XY = ' + poses;
        result.append(p);
      }
    };
    wrap.append(exchange);
  }
  if(spec.overlap){
    const diagnostic=document.createElement('details'),title=document.createElement('summary');
    title.textContent='Outside the contract: overlapping arrivals';
    const launch=document.createElement('button'),result=document.createElement('div');
    launch.textContent='Compare explicit orders';
    launch.onclick=()=>{
      const witness=overlapWitness(component,spec.overlap);
      result.replaceChildren();
      for(const line of ['Independent runs from the selected initial bit. '+witness.rejection,
        ...witness.orders.map(r=>r.order.join(' → ')+' | '+r.exits.join(', ')+' | State '+r.value)]){
        const p=document.createElement('p');p.textContent=line;result.append(p);
      }
    };
    diagnostic.append(title,launch,result);wrap.append(diagnostic);
  }
  reset();return {pause:()=>{halt();show();},dispose:()=>{halt();wrap.remove();}};
}
