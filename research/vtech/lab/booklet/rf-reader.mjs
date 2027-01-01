import {playback} from './controls.mjs';
import {wiringLayout} from './rf-layout.mjs';
import {rfBit, rfDecjz} from './library/rf-bit.mjs';
import {sharedFromRF} from './library/shared-from-rf.mjs';

const choices = ['00','01','10','11'];
const cleared = ['00','11'];
export const rfLessons = [
  {id:'rf-bit', name:'RF-bit', poses:choices, make:s=>rfBit(+s[0],+s[1]), copy:[
    '07 · The Shared Bit and the RF-bit','RF-bit',
    'READ reports the stored digit without changing it. FLIP complements it. Two Shared Bits X and Y store the digit as the parity of their poses.',
    'Start at XY = 10. Read twice. Does the digit or the pair of poses change?',
    'A lone Shared Bit loses the answer when its pose is restored through Blind. The second Shared Bit preserves the logical digit through the return.'
  ]},
  {id:'rf-decjz', name:'DECJZ with RF-bits', poses:choices.flatMap(b=>choices.map(a=>b+a)), make:rfDecjz, copy:[
    '08 · Decrement or jump if zero','DECJZ with two RF-bits',
    'Read A, the low digit. If A is zero, read B. Two zeros take the Zero outlet; otherwise flip the first one and every lower digit.',
    'Start at BA = 10. Which track makes the marble continue after the intermediate 00?',
    'A.R1 and B.Done can merge because both require A.FLIP as the same continuation.'
  ]},
  {id:'shared-from-rf', name:'Shared Bit from RF-bits', poses:choices.flatMap(t=>cleared.flatMap(p=>cleared.map(q=>t+p+q))), make:s=>sharedFromRF(s.slice(0,2),s.slice(2,4),s.slice(4)), copy:[
    '11 · Universality','Shared Bit made from RF-bits',
    'Three RF-bits T, P and Q and two Merges implement the Shared Bit. T stores the digit. P and Q distinguish the two continuations and both clear at readiness.',
    'Try S (Branch) and L (Blind) without resetting. Do P and Q return to zero?',
    'P alone cannot distinguish the two destinations of its Done outlet. Q supplies the second return path.'
  ]},
];
export const rfById = new Map(rfLessons.map(s=>[s.id,s]));
function pair(s,id) {
  return ['X','Y'].map(x=>s.children[id==='RF'?x:id+'/'+x].children[(id==='RF'?x:id+'/'+x)+'/D'].value).join('');
}
const digit = xy=>String(Number(xy[0]!==xy[1]));
export function rfState(node,s) {
  if(node.id==='RF') {const xy=pair(s,'RF');return {poses:xy, value:digit(xy), children:{X:xy[0],Y:xy[1]}};}
  const names=node.id==='Guard'?['B','A']:['T','P','Q'];
  const pairs=names.map(id=>pair(s.children[id],id));
  return {poses:pairs.join(''), value:pairs.map(digit).join(''), children:Object.fromEntries(names.map((id,i)=>[id,digit(pairs[i])]))};
}
// One source of observed transitions for the compact table. Each physical
// representative is exercised before logically equivalent rows are combined.
export function rfRows(spec) {
  const rows=new Map();
  for(const poses of spec.poses) {
    const node=spec.make(poses);
    for(const inlet of node.inputs) {
      const s=node.session(), before=rfState(node,s.state);
      const r=s.run({[inlet]:[{id:'caller',material:'C'}]},{limit:2048});
      if(!r.ready) throw Error('Incomplete RF transition');
      const after=rfState(node,s.state), exits=Object.entries(r.outputs).flatMap(([p,ts])=>ts.map(t=>p+': '+t.material));
      const key=inlet+'|'+before.value, row=[inlet,before.value,after.value,exits.join(', ')];
      if(rows.has(key)&&JSON.stringify(rows.get(key))!==JSON.stringify(row)) throw Error('Representation changes contract');
      rows.set(key,row);
    }
  }
  return [...rows.values()];
}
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
  for(const child of node.children) {
    const [x,y,w,h]=boxes[child.id];
    const g=svgEl('g',{'data-component':child.id});
    g.append(svgEl('rect',{x,y,width:w,height:h,rx:5,class:child.children.length?'composite':'leaf'}));
    g.append(svgEl('text',{x:x+w/2,y:y+16,'text-anchor':'middle',class:'rf-label'},child.id+' · '+(child.kind.toLowerCase().includes('shared')?'Shared Bit':child.kind)));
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
  for(const [inlet,before,after,out]of rows){const tr=body.insertRow();for(const v of [inlet+': C',before,after,out])tr.insertCell().textContent=v;}
  return t;
}
// Both views observe the same nested interpreter. UMC projects public
// component contacts; VTech semantics exposes individual leaf contacts.
export function mountRF(host,node,spec,mode){
  const wrap=document.createElement('section');wrap.className='rf-reader';
  const barHost=document.createElement('div'), status=document.createElement('output');
  status.className='rf-status';status.setAttribute('aria-live','polite');
  const state=document.createElement('div');state.className='rf-state';
  const model=makeMap(node);
  const note=document.createElement('p');note.className='caption';note.textContent='Dashed wires: height not assigned. Control marble C; one request at a time.';
  const details=document.createElement('details');details.className='observations';
  const sum=document.createElement('summary');sum.textContent='Run details';const log=document.createElement('ol');details.append(sum,log);
  const contract=document.createElement('details');const ct=document.createElement('summary');ct.textContent='Transition table';contract.append(ct,table(spec,rfRows(spec)));
  wrap.append(state,model.svg,status,barHost,note,details,contract);host.replaceChildren(wrap);
  const rootEdges=new Set(node.wires.map(w=>w.from));
  let run, pending, timer, rounds, ids=0, exit, trace, active, failure;
  function reset(){
    halt();run=node.session();pending=false;rounds=0;exit=[];trace=[];active=new Set();failure=null;log.replaceChildren();show();
  }
  function halt(){clearTimeout(timer);timer=null;}
  const bar=playback(barHost,{fields:[{id:'inlet',label:'Inlet',options:node.inputs.map(value=>({value,label:value}))}],
    speed:{value:5,values:[1,2,5,10]},
    run:play,resume:play,pause:()=>{halt();show();}, reset,step:()=>{halt();advance();},
    extra:[{id:'finish',label:'Finish',invoke:()=>{halt();if(!pending)advance();for(let i=0;pending&&i<2048;i++)advance();}}]});
  function show(){
    const s=rfState(node,run.state);
    state.textContent=(node.id==='RF'?'Digit ':node.id==='Guard'?'BA ':'TPQ ')+s.value+'  ·  poses '+s.poses;
    status.textContent=failure??(pending?'In flight':exit.length?'Outlet '+exit.join(', ')+' · Ready':'Ready');
    wrap.dataset.ready=String(!pending&&!failure);wrap.dataset.value=s.value;wrap.dataset.poses=s.poses;wrap.dataset.exit=exit.join(', ');
    wrap.dataset.rounds=String(rounds);model.show(s,active);
    bar.update({phase:failure?'failed':timer?'running':pending?'paused':'ready'});
  }
  function advance(){
    if(failure)return;
    const start=!pending;
    if(start){rounds=0;exit=[];trace=[];log.replaceChildren();}
    try{
      const arrival=start?{[bar.values.inlet]:[{id:'caller-'+(++ids),material:'C'}]}:{};
      const r=run.step(arrival);rounds++;pending=!r.ready;
      const direct=r.paths.filter(p=>rootEdges.has(p.from));
      // Logical connections and actual leaf events are kept distinct.
      if(direct.length)active=new Set(direct.map(p=>p.from));
      const lines=mode==='umc'?direct.map(p=>p.from+' → '+p.to):r.events.map(e=>e.token.material+' · '+e.id+'.'+e.input+' → '+(e.output??'held'));
      for(const line of lines){trace.push(line);const li=document.createElement('li');li.textContent=line;log.append(li);}
      exit.push(...Object.entries(r.outputs).flatMap(([p,ts])=>ts.map(t=>p+': '+t.material)));
      if(!pending)halt();
      if(rounds>2048){failure='Round limit reached';halt();}
    }catch(e){failure=e.message;halt();}
    show();
  }
  function play(){halt();timer=setTimeout(play,800/Number(bar.speed));advance();}
  if(node.id==='RF'){
    const exchange=document.createElement('details');const title=document.createElement('summary');title.textContent='Compare request order (Abelian test)';exchange.append(title);
    const button=document.createElement('button');button.textContent='Compare from 00';const result=document.createElement('div');exchange.append(button,result);
    button.onclick=()=>{
      result.replaceChildren();
      for(const orders of [['READ','FLIP','READ'],['FLIP','READ','READ']]){
        const n=rfBit(),s=n.session(), exits=[];
        for(const inlet of orders){const r=s.run({[inlet]:[{id:'caller',material:'C'}]});exits.push(...Object.entries(r.outputs).flatMap(([p,t])=>t.map(()=>p)));}
        const p=document.createElement('p');p.textContent=orders.join(' → ')+'  |  '+exits.join(', ')+'  |  XY = '+rfState(n,s.state).poses;result.append(p);
      }
    };
    wrap.append(exchange);
  }
  reset();return {pause:()=>{halt();show();},dispose:()=>{halt();wrap.remove();}};
}
