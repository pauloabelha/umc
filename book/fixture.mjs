import {describe} from '../research/vtech/lab/booklet/library/index.mjs';
import {simpleExperiment} from '../research/vtech/lab/booklet/loop/simple.mjs';
import {bench} from '../research/vtech/lab/booklet/bench.mjs';
import {fixtureModel} from '../research/vtech/lab/booklet/library/fixture-model.mjs';
import {fixtureWindows} from './fixtures.mjs';
import '../research/vtech/lab/booklet/embed.mjs';

const $=id=>document.getElementById(id);
const query=new URLSearchParams(location.search);
const address=Object.values(fixtureWindows).find(f=>f.id===query.get('component'));
const root=describe(null,'simple-loop',simpleExperiment());
const descend=n=>[n,...n.children.flatMap(descend)];
const component=address&&descend(root).find(n=>n.id===address.id);
const buttons=[...document.querySelectorAll('[data-mode]')];
let session;
if(!component){
  $('fixture').textContent='Unknown Component address.';
  for(const button of buttons)button.disabled=true;
}else{
  document.title=address.title;
  component.render($('contract'));
  const meta=component.describe();
  $('scope').textContent=meta.limits+' Model fixture: M is one nominal test sphere. '+address.evidence;
  const modes={semantic:meta.capabilities.semantic,physics:meta.capabilities.physical};
  function mode(key){
    if(!modes[key])return;
    session?.dispose();
    for(const b of buttons)b.setAttribute('aria-pressed',String(b.dataset.mode===key));
    session=component.render($('fixture'),{renderer:(node,host)=>bench(host,fixtureModel(node,key))});
  }
  for(const b of buttons){
    b.disabled=!modes[b.dataset.mode];b.onclick=()=>mode(b.dataset.mode);
  }
  mode('semantic');
  addEventListener('pagehide',()=>session?.dispose(),{once:true});
}
