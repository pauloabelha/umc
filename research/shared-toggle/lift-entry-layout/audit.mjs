import {intake,rotor,sideSpans,moved,rotated,separation,rotationRadius} from './layout.mjs';
const threshold=.0001, maxHeight=.205, maxAngle=85*Math.PI/180;
const lo=([a])=>a, hi=([,b])=>b, mid=([a,b])=>(a+b)/2, width=([a,b])=>b-a;
const split=range=>[[lo(range),mid(range)],[mid(range),hi(range)]];
function certify({a,b,rotA=false,moveB=false}) {
  const r=rotA?rotationRadius(a):0;
  const stack=[[[0,rotA?maxAngle:0],[0,moveB?maxHeight:0]]];
  let minCertificate=Infinity, cells=0;
  while(stack.length) {
    const [angle,height]=stack.pop();
    const q=mid(angle), h=mid(height);
    const gap=separation(rotA?rotated(a,q):a,moveB?moved(b,h):b);
    cells++;
    if(gap<threshold) return {a:a.id,b:b.id,pass:false,reason:gap<0?'overlap':'below-margin',q,h,gap,cells};
    const errQ=r*width(angle)/2, errH=width(height)/2;
    // Subtract a round-off guard; the motion error bounds all fixed projections.
    const bound=gap-errQ-errH-1e-10;
    if(bound>=threshold) {
      minCertificate=Math.min(minCertificate,bound);
      continue;
    }
    if(cells>=100000||Math.max(errH,errQ)<1e-9)
      return {a:a.id,b:b.id,pass:false,reason:'unresolved',q,h,gap,cells};
    if(errQ>=errH) for(const s of split(angle)) stack.push([s,height]);
    else for(const s of split(height)) stack.push([angle,s]);
  }
  return {a:a.id,b:b.id,pass:true,minCertificate,cells};
}
const newSideTrial=process.argv.includes('--side-trim');
const combinations=newSideTrial ? [[true,true,false],[true,true,true]]
  : [false,true].flatMap(floor=>[false,true].map(rail=>[floor,rail,false]));
const trials=combinations.map(([trimFloor,trimRails,trimSides])=>{
  const {feed,tray}=intake({trimFloor,trimRails,trimSides});
  const pairs=feed.flatMap(a=>tray.map(b=>({a,b,moveB:true})))
    .concat(rotor.flatMap(a=>feed.map(b=>({a,b,rotA:true}))))
    .concat(rotor.flatMap(a=>tray.map(b=>({a,b,rotA:true,moveB:true}))));
  const sweep=pairs.map(certify);
  const side=sideSpans.flatMap(([id,x0,x1])=>[...feed,...tray].map(b=>{
    const gap=Math.max(x0-b.p[0]-b.half[0],b.p[0]-b.half[0]-x1);
    return {a:id,b:b.id,gap,pass:gap>=threshold};
  }));
  return {trimFloor,trimRails,...(newSideTrial?{trimSides}:{}),sweep,side,pass:[...sweep,...side].every(r=>r.pass),
    witnesses:{
      floorAtBottom:separation(feed[1],tray[0]),
      shaftAt45:separation(rotated(rotor[1],Math.PI/4),feed[2])
    }};
});
console.log(JSON.stringify({threshold,trials},null,2));
