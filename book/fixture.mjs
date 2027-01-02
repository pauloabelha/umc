import {bench} from '../research/vtech/lab/booklet/bench.mjs';
import {fixtureModel} from '../research/vtech/lab/booklet/library/fixture-model.mjs';
import {fixtureWindows} from './fixtures.mjs';
import {fixtureComponent,fixtureProjection} from './fixture-components.mjs';
import {mountRF} from '../research/vtech/lab/booklet/rf-reader.mjs';
import '../research/vtech/lab/booklet/embed.mjs';

const $=id=>document.getElementById(id);
const query=new URLSearchParams(location.search);
const address=Object.values(fixtureWindows).find(f=>f.id===query.get('component'));
const buttons=[...document.querySelectorAll('[data-mode]')];
const projection=address&&fixtureProjection(address);
let session, component, modes, selected='semantic';
function mode(key){
  if(!modes[key])return;
  selected=key;
  session?.dispose();
  for(const b of buttons)b.setAttribute('aria-pressed',String(b.dataset.mode===key));
  session=component.render($('fixture'),{renderer:(node,host)=>projection?mountRF(host,node,projection,key==='semantic'?'umc':'native'):bench(host,fixtureModel(node,key))});
}
function select(profile){
  component=fixtureComponent(address,profile);
  component.render($('contract'));
  const meta=component.describe();
  $('scope').textContent=meta.limits+(projection?' ':' Model fixture: M is one nominal test sphere. ')+(profile??address).evidence;
  $('scope').textContent+=' Changing the execution layer starts a fresh run.';
  modes={semantic:meta.capabilities.semantic,native:!!projection&&meta.capabilities.semantic,physics:meta.capabilities.physical};
  if(projection&&!modes.physics)$('scope').textContent+=' VTech physics: no connected assembly.';
  for(const b of buttons){b.disabled=!modes[b.dataset.mode];if(b.dataset.mode==='native')b.hidden=!projection;}
  mode(modes[selected]?selected:'semantic');
}
if(!address){
  $('fixture').textContent='Unknown Component address.';
  for(const button of buttons)button.disabled=true;
}else{
  document.title=address.title;
  for(const b of buttons)b.onclick=()=>mode(b.dataset.mode);
  if(address.profiles){
    $('profile-label').hidden=false;
    $('profile-caption').textContent=(address.profileLabel??'Arrangement')+' (resets simulation)';
    $('profile').setAttribute('aria-label',address.profileLabel??'Arrangement');
    for(const p of address.profiles)$('profile').add(new Option(p.label,p.id));
    $('profile').onchange=()=>select(address.profiles.find(p=>p.id===$('profile').value));
  }
  select(address.profiles?.[0]);
  addEventListener('pagehide',()=>session?.dispose(),{once:true});
}
