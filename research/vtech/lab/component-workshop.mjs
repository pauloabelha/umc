import {lessons,createLesson} from './curriculum.mjs';
import {ComponentTop} from './component-top.mjs';
const $=id=>document.getElementById(id);
const ordered=['t-gate','closed-loop','two-tracks','toggle-loop','not','and','or','nand','xor','half-adder','two-bit-carry','inc-register','two-bit-counter','decjz','universal','tic-tac-toe'];
const names={'t-gate':'Bit','closed-loop':'Loop','two-tracks':'Rails','toggle-loop':'One-bit loop','half-adder':'Adder','two-bit-carry':'Carry','inc-register':'INC','two-bit-counter':'Counter',decjz:'DECJZ',universal:'Universal','tic-tac-toe':'Tic-tac-toe'};
let selected='tic-tac-toe',run,top,playing=false,busy=false,epoch=0;
for(const id of ordered){const b=document.createElement('button');b.textContent=names[id]??id.toUpperCase();b.dataset.componentTab=id;b.setAttribute('aria-pressed',String(id===selected));b.onclick=()=>void select(id);$('component-tabs').append(b);}
function render(){
 const s=run.state,info=top.draw(),bits=Object.entries(s.componentStates??{}).filter(([,v])=>v!==null).map(([k,v])=>k+' = '+(v==='left'?0:v==='right'?1:v)),observed=s.logic?.completed?.at(-1)?.outputs;
 $('lesson-state').textContent=bits.join(' · ')||'No retained bit exposed';
 $('lesson-verdict').textContent=run.verdict.toUpperCase();$('lesson-output').textContent=observed?Object.entries(observed).map(([k,v])=>k+' = '+v.value).join(' · '):s.result?String(s.result.output??s.result.status):'Waiting for completed output';
 $('lesson-laps').textContent=s.current.laps??0;$('lesson-active').textContent=info.active;$('lesson-cell').textContent=info.cell?info.cell.join(', ')+' · '+info.source:'No cell';$('lesson-parts').textContent=info.parts+' modeled body instances';
 if(run.verdict!=='running')playing=false;
 $('lesson-run').textContent=playing?'Pause':'Run';$('lesson-run').disabled=run.verdict!=='running';$('lesson-step').disabled=run.verdict!=='running';
}
async function load(id,a=0,b=0){
 const own=++epoch;playing=false;
 // Let a currently executing semantic step finish before disposing the session.
 while(busy)await new Promise(r=>setTimeout(r,10));
 const old=run;run=null;if(old)await old.dispose();if(own!==epoch)return;
 const spec=lessons.find(l=>l.id===id);
 const blocked=spec.kind==='blocked';
 $('lesson-page').innerHTML=`<section class="card lesson-live"><div class="eyebrow">NATIVE COMPONENT · ${spec.kind==='blocked'?'OPEN CONTRACT':'SEMANTIC LOCAL TRANSITIONS'}</div><div class="live-columns"><div><h2>${spec.title}</h2><p>${spec.desc}</p><div class="lesson-readout"><span>Result</span><strong id="lesson-verdict">${blocked?'OPEN':'Loading'}</strong><span>Retained state</span><b id="lesson-state">—</b><span>Output</span><b id="lesson-output">—</b><span>Completed cycles</span><b id="lesson-laps">0</b></div></div><div><h2>Assembly · top view</h2><p class="geometry-label">${blocked?'No qualified assembly.':'Same modeled bodies as the 3D prototype; not an unmodified VTech kit.'}</p>${blocked?'<div class="stock-status">No geometry emitted. The VTech lowering is missing.</div>':'<canvas id="lesson-canvas" width="650" height="360" aria-label="Orthographic projection of actual model geometry"></canvas><p class="mono" id="lesson-cell"></p><p class="mono" id="lesson-active"></p><p class="geometry-label" id="lesson-parts"></p>'}</div></div>${blocked?'':`<div class="lesson-tools"><label>A / bit <select id="lesson-a"><option>0</option><option>1</option></select></label><label>B <select id="lesson-b"><option>0</option><option>1</option></select></label><label>Speed <select id="lesson-speed"><option value=".25">0.25×</option><option value="1" selected>1×</option><option value="4">4×</option><option value="16">16×</option></select></label><button id="lesson-run" class="primary">Run</button><button id="lesson-step">Step</button><button id="lesson-reset">Reset</button></div><p class="geometry-label">Discrete semantic port checkpoints. No invented continuous path. <a href="./circuits.html?lesson=${id}&mode=physical">3D physics model ↗</a></p>`}</section>`;
 if(blocked)return;
 $('lesson-a').value=a;$('lesson-b').value=b;
 try{const next=await createLesson(id,{mode:'semantic',a,b});if(own!==epoch){await next.dispose();return;}run=next;top=new ComponentTop($('lesson-canvas'),run);
  $('lesson-a').onchange=$('lesson-b').onchange=()=>void load(id,+$('lesson-a').value,+$('lesson-b').value);
  $('lesson-reset').onclick=()=>void load(id,+$('lesson-a').value,+$('lesson-b').value);
  $('lesson-run').onclick=()=>{if(run?.verdict==='running'){playing=!playing;render();}};
  $('lesson-step').onclick=()=>{playing=false;void step();};render();
 }catch(e){if(own===epoch)$('lesson-verdict').textContent='ERROR: '+e.message;}
}
async function step(){if(!run||busy||run.verdict!=='running')return;busy=true;const current=run;try{await current.step();if(current===run&&selected!=='tic-tac-toe')render();}finally{busy=false;}}
async function select(id){selected=id;for(const b of $('component-tabs').children)b.setAttribute('aria-pressed',String(b.dataset.componentTab===id));if(id==='tic-tac-toe'){++epoch;playing=false;$('lesson-page').hidden=true;$('game-page').hidden=false;return;}window.__gameWorkbench?.pause();$('game-page').hidden=true;$('lesson-page').hidden=false;await load(id);}
let last=0;function frame(now){requestAnimationFrame(frame);if(playing&&selected!=='tic-tac-toe'&&!busy&&run&&now-last>=350/Number($('lesson-speed').value)){last=now;void step();}}requestAnimationFrame(frame);
window.__componentWorkshop={get selected(){return selected},get run(){return run},get top(){return top},get playing(){return playing}};
