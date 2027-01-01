import {Component} from '../component.js';
import {registerValue} from '../machine/increment-register.js';
import {benchCatalog, makeExperiment} from './catalog.js';

// A single part in a demonstration circuit keeps its own structural level.
export function experimentLevel({circuit}) {
  return circuit.instances.length === 1 ? Component.describe(circuit.instances[0]).level : circuit.level;
}

// Read display metadata once per installation. The lesson owns the meaning
// of its gates, and the view only renders the resulting text and values.
export function experimentPresentation(experiment) {
  const {circuit, program, registerBanks, registerBits} = experiment;
  const parts = new Map(circuit.instances.map(instance => [instance.id, Component.describe(instance).presentation]));
  const banks = Object.entries(registerBanks ?? (registerBits ? {register:registerBits} : {}));
  const addresses = experiment.trackBetweenInstructions && new Set(program.map(item => item.id));
  return {
    repeatable: parts.size === 1 && parts.get(circuit.instances[0].id)?.repeatable === true,
    traceColor: id => parts.get(id)?.traceColor ?? 'neutral',
    dashboard: !!program || banks.length > 0,
    instructions(session, marble, time) {
      if (!addresses) return {current:marble.component};
      const history = session.marbleHistory(marble.id, {time, limit:2, components:addresses});
      return {current:history.at(-1)?.component, previous:history.at(-2)?.component};
    },
    readout(states) {
      const registers = banks.map(([name, ids]) => {
        if (!ids.every(id => ['left','right'].includes(states?.[id])))
          return {name, value:'—', bits:'Awaiting state'};
        const value = registerValue(ids, states);
        return {name, value:String(value), bits:value.toString(2).padStart(ids.length, '0')};
      });
      const gate = states ? experiment.gateReadout?.(states, registers) : null;
      return {gate:gate ?? '—', registers};
    },
  };
}

export const browserItems = benchCatalog.map(item => {
  const experiment = makeExperiment({component:item.id});
  const level = experimentLevel(experiment);
  const physical = experiment.circuit.physicalSupported && (!item.modes || item.modes.includes('cpu'));
  const category = item.step ? 'Build path' : !physical ? 'Route experiments' :
    level === 0 ? 'Simple parts' : 'Assemblies';
  return {
    id:item.id, label:item.label, description:item.description, step:item.step ?? null, level, category,
    href:`/simulator/?component=${item.id}&mode=${physical ? 'cpu' : 'semantic'}`,
  };
}).sort((a,b)=>(a.step??Infinity)-(b.step??Infinity)||b.level-a.level);

export function mountComponentBrowser() {
  const host=document.getElementById('component-browser');
  host.innerHTML='<div class="browser-heading"><h2>Build toward a computer</h2><span>Motion → memory → carry</span></div><p class="browser-level-guide">Start with the numbered builds. Simple parts and route experiments are separate. Level means assembly depth, not height.</p><div class="browser-filters" role="group" aria-label="Component categories"></div><div class="browser-navigation"><button type="button" aria-label="Previous components">←</button><div class="component-row" tabindex="0" role="region" aria-label="Component selection"></div><button type="button" aria-label="Next components">→</button></div>';
  const row=host.querySelector('.component-row');
  for(const item of browserItems) {
    const link=document.createElement('a');
    link.className='browser-card';link.href=item.href;link.dataset.item=item.id;link.dataset.category=item.category;link.dataset.level=String(item.level);
    for(const [tag,text] of [['span',item.step ? `STEP ${item.step} · COLLISION SIMULATION` : `Level ${item.level} · ${item.category}`],['strong',item.label],['small',item.description]]) {
      const child=document.createElement(tag);child.textContent=text;link.append(child);
    }
    row.append(link);
  }
  const cards=[...row.children];
  for(const category of ['All','Build path','Simple parts','Assemblies','Route experiments']) {
    const button=document.createElement('button');button.type='button';button.textContent=category;
    button.setAttribute('aria-pressed',String(category==='All'));
    button.onclick=()=>{
      for(const filter of host.querySelectorAll('.browser-filters button'))filter.setAttribute('aria-pressed',String(filter===button));
      for(const card of cards)card.hidden=category!=='All'&&card.dataset.category!==category;
      row.scrollLeft=0;
    };
    host.querySelector('.browser-filters').append(button);
  }
  const arrows=host.querySelectorAll('.browser-navigation > button');
  arrows.forEach((button,index)=>button.onclick=()=>row.scrollBy({left:(index?1:-1)*row.clientWidth*.8,behavior:matchMedia('(prefers-reduced-motion: reduce)').matches?'instant':'smooth'}));
  row.addEventListener('keydown',event=>{
    if(event.target!==row||!['ArrowLeft','ArrowRight'].includes(event.key))return;
    event.preventDefault();arrows[event.key==='ArrowRight'?1:0].click();
  });
  new ResizeObserver(()=>{
    const selected=row.querySelector('[aria-current="page"]:not([hidden])');
    if(selected)row.scrollLeft=selected.offsetLeft-4;
  }).observe(row);
  return id=>{
    for(const card of cards) {
      if(card.dataset.item===id){card.setAttribute('aria-current','page');row.scrollLeft=card.offsetLeft-4;}
      else card.removeAttribute('aria-current');
    }
  };
}
