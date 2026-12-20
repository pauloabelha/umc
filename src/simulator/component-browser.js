import {benchCatalog, makeExperiment} from './catalog.js';

const primitives = new Set(['straight-track', 'curve-track', 'ramp', 'ferry', 't-gate']);
// Use the model's composition depth, not category names or physical height.
// A standalone primitive's Circuit is only a demonstration wrapper.
export function experimentLevel({circuit}) {
  return circuit.instances.length === 1 ? circuit.instances[0].component.level : circuit.level;
}

export const browserItems = [
  ...benchCatalog.map(item => ({id:item.id, label:item.label, description:item.description,
    level:experimentLevel(makeExperiment({component:item.id})),step:item.step??null,
    category:item.step?'Build path':item.modes?.includes('cpu')?'Collision experiments':item.modes?'Route experiments':primitives.has(item.id)?'Simple parts':'Assemblies',
    href:`/simulator/?component=${item.id}&mode=${item.modes?.[0]??'cpu'}`})),
].sort((a,b)=>(a.step??Infinity)-(b.step??Infinity)||b.level-a.level);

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
  for(const category of ['All','Build path','Simple parts','Assemblies','Collision experiments','Route experiments']) {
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
