import {getDocument, GlobalWorkerOptions} from 'pdfjs-dist';
import worker from 'pdfjs-dist/build/pdf.worker.min.mjs?url';
import edition from './edition.json';
import {fixtureWindows} from './fixtures.mjs';
GlobalWorkerOptions.workerSrc=worker;
const $=id=>document.getElementById(id);
const pdfUrl='/book/'+edition.pdf;
const pdf=getDocument({url:pdfUrl,isEvalSupported:false}).promise;
const chapter=$('chapter');
const sections=edition.sections;
const byId=new Map(sections.map((s,i)=>[s.id,{...s,index:i}]));
let active, observer, activeFrame, generation=0;
const node=(tag,klass,txt)=>{
  const el=document.createElement(tag);
  if(klass)el.className=klass;
  if(txt!==undefined)el.textContent=txt;
  return el;
};
const title=id=>id.replace(/^direct-/,'').replaceAll('-',' ');
function resolve(hash){
  const key=decodeURIComponent(hash.replace(/^#/,'')||'loop');
  if(byId.has(key))return {section:byId.get(key)};
  if(edition.anchors[key])return {section:byId.get(edition.anchors[key]),anchor:key};
  const match=/^page-(\d+)$/.exec(key);
  if(match){
    const n=Number(match[1]);
    const section=sections.find(s=>s.blocks.some(b=>b.page===n));
    if(section)return {section:byId.get(section.id),page:n};
  }
  return {section:byId.get('loop')};
}
function move(i){if(sections[i])location.hash=sections[i].id}
function closeFrame(){
  if(!activeFrame)return;
  const {frame,buttons}=activeFrame;
  frame.remove();
  buttons.forEach(b=>{b.textContent=b.dataset.title;b.setAttribute('aria-expanded','false')});
  activeFrame=null;
}
function simulator(keys){
  const box=node('section','sim-window');
  const header=node('div','sim-header');
  header.append(node('span','label','Live simulation'));
  const choices=node('div','sim-choice');
  const buttons=[];
  for(const key of [...new Set(keys)]){
    const fixture=fixtureWindows[key];
    const label=fixture?.title??title(key.split('&')[0]);
    const button=node('button','primary',label==='loop'?'Run loop':'Run '+label);
    button.type='button';button.dataset.title=button.textContent;
    button.setAttribute('aria-expanded','false');buttons.push(button);
    button.onclick=()=>{
      if(activeFrame?.button===button){closeFrame();return}
      closeFrame();
      const frame=node('iframe');
      frame.title='Live simulator: '+label;
      const query=new URLSearchParams('lesson='+key);
      query.set('embed','1');
      if(!query.has('layer'))query.set('layer','native');
      frame.src=fixture?'/book/fixture.html?embed=1&component='+encodeURIComponent(fixture.id):'/research/vtech/lab/booklet/index.html?'+query;
      frame.height='590';
      frame.allow='fullscreen';
      box.append(frame);
      activeFrame={frame,buttons,button};
      button.textContent='Close';button.setAttribute('aria-expanded','true');
    };
    choices.append(button);
  }
  header.append(choices);box.append(header);
  return box;
}
window.addEventListener('message',e=>{
  if(e.origin!==location.origin||e.source!==activeFrame?.frame.contentWindow)return;
  if(e.data?.type==='umc-booklet-height'&&Number.isFinite(e.data.height)){
    activeFrame.frame.height=String(Math.ceil(Math.min(10000,Math.max(390,e.data.height))));
  }
});
function figure(b,gen){
  const [x0,y0,x1,y1]=b.rect,w=x1-x0,h=y1-y0;
  const host=node('figure','figure');
  host.style.aspectRatio=w+'/'+h;
  const canvas=node('canvas');
  canvas.setAttribute('role','img');canvas.setAttribute('aria-label',b.text||'Figure from the Fixed Wiring edition');
  host.append(canvas);
  if(b.links?.length){
    const overlay=node('div','overlay');
    for(const link of b.links){
      const a=node('a');a.href=link.href;
      if(link.href.startsWith('https://')){a.target='_blank';a.rel='noopener'}
      a.setAttribute('aria-label',link.href.startsWith('#page-')?'Go to page '+link.href.slice(6):'Open reference');
      const [x,y,ww,hh]=link.rect;
      Object.assign(a.style,{left:100*x/w+'%',top:100*y/h+'%',width:100*ww/w+'%',height:100*hh/h+'%'});
      overlay.append(a);
    }
    host.append(overlay);
  }
  host.render=async()=>{
    if(gen!==generation||!host.isConnected)return;
    try{
      const page=await (await pdf).getPage(b.page);
      if(gen!==generation||!host.isConnected)return;
      const scale=Math.min(3,Math.max(1.4,host.clientWidth/w*Math.min(devicePixelRatio,2)));
      canvas.width=Math.ceil(w*scale);canvas.height=Math.ceil(h*scale);
      await page.render({canvasContext:canvas.getContext('2d',{alpha:false}),viewport:page.getViewport({scale}),transform:[1,0,0,1,-x0*scale,-y0*scale]}).promise;
      canvas.dataset.rendered='true';
    }catch(e){
      if(host.isConnected){const error=node('p','figure-error','Figure unavailable. ');const a=node('a',null,'Open PDF page '+b.page);a.href=pdfUrl+'#page='+b.page;error.append(a);host.replaceChildren(error)}
      console.error(e);
    }
  };
  return host;
}
function show(){
  const {section:s,anchor,page}=resolve(location.hash);
  if(active?.id!==s.id){
    closeFrame();observer?.disconnect();generation++;active=s;
    chapter.replaceChildren();
    const frag=document.createDocumentFragment();
    const seen=new Set(), seenPages=new Set();
    for(const b of s.blocks){
      const ids=b.anchors||[];
      if(!seenPages.has(b.page)){
        const mark=node('span');mark.id='page-'+b.page;mark.dataset.page=b.page;frag.append(mark);seenPages.add(b.page);
      }
      for(const id of ids){const mark=node('span');mark.id=id;frag.append(mark)}
      let el;
      switch(b.type){
        case 'chapter':
          el=node('div');el.append(node('div','kicker',(/^\d+$/.test(b.tag)?'Chapter ':'Appendix ')+b.tag),node('h1',null,b.title));break;
        case 'heading':el=node('h2',null,b.title);break;
        case 'note':el=node('aside','note');el.append(node('strong',null,b.title));{const p=node('p');p.innerHTML=b.html;el.append(p)}break;
        case 'exercise':el=node('div','exercise');{const lab=node('div','exercise-label'),a=node('a',null,'Answer →');a.href='#a'+b.num;lab.append(node('span',null,'Exercise '+b.num+' · Grade '+b.grade),a);const p=node('p');p.innerHTML=b.html;el.append(lab,p)}break;
        case 'figure':el=figure(b,generation);break;
        default:el=node('p','prose');el.innerHTML=b.html;break;
      }
      frag.append(el);
      // All simulator destinations are authored by the canonical book.
      const lessons=[...(b.lessons||[]),...ids.filter(id=>Object.hasOwn(fixtureWindows,id))].filter(key=>!seen.has(key));
      if(lessons.length){lessons.forEach(key=>seen.add(key));frag.append(simulator(lessons))}
    }
    chapter.append(frag);
    observer=new IntersectionObserver(entries=>{for(const entry of entries)if(entry.isIntersecting){observer.unobserve(entry.target);entry.target.render()}},{rootMargin:'500px'});
    chapter.querySelectorAll('.figure').forEach(el=>observer.observe(el));
    $('location').textContent='Pages '+s.page+'–'+s.blocks.at(-1).page+' / '+edition.pages;
    document.title=s.title+' · Universal Marble Computer';
    for(const id of ['prev','prev-bottom'])$(id).disabled=s.index===0;
    for(const id of ['next','next-bottom'])$(id).disabled=s.index===sections.length-1;
    $('next-bottom').textContent=sections[s.index+1]?'Continue: '+sections[s.index+1].title+' →':'End';
    for(const a of $('toc').querySelectorAll('a'))a.setAttribute('aria-current',a.hash==='#'+s.id?'page':'false');
  }
  $('contents').classList.remove('open');$('contents-toggle').setAttribute('aria-expanded','false');
  requestAnimationFrame(()=>{
    if(anchor||page){const target=anchor||'page-'+page;document.getElementById(target)?.scrollIntoView()}
    else window.scrollTo(0,0)
  });
}
for(const s of sections){
  const a=node('a');a.href='#'+s.id;a.append(node('span',null,s.tag),node('span',null,s.title));$('toc').append(a);
}
$('contents-toggle').onclick=()=>{const open=$('contents').classList.toggle('open');$('contents-toggle').setAttribute('aria-expanded',String(open))};
for(const id of ['prev','prev-bottom'])$(id).onclick=()=>move(active.index-1);
for(const id of ['next','next-bottom'])$(id).onclick=()=>move(active.index+1);
window.addEventListener('hashchange',show);
show();
