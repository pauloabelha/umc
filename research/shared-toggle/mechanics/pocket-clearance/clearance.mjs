const a=.84, N=4096, lo=-a, hi=a;
const clampDist=(x,c,h)=>Math.max(Math.abs(x-c)-h,0);
const boxes=[-1,1].flatMap(s=>[
 ...[-.013,.013].map(z=>({x:s*.06,y:0,z,hx:.018,hy:.002,hz:.007})),
 ...[-1,1].flatMap(d=>[-.013,.013].map(z=>({x:s*.06+d*.018,y:.022,z,hx:.002,hy:.024,hz:.007})))
]);
let min=Infinity;
for(let i=0;i<=N;i++){
 const t=lo+(hi-lo)*i/N;
 for(const q of [-.054,.054]) {
  const r=-.05,z=-.0015;
  const x=Math.cos(t)*q+Math.sin(t)*r,y=-Math.sin(t)*q+Math.cos(t)*r;
  for(const b of boxes)min=Math.min(min,Math.hypot(clampDist(x,b.x,b.hx),clampDist(y,b.y,b.hy),clampDist(z,b.z,b.hz))-.002);
 }
}
const slack=Math.hypot(.054,.05)*(hi-lo)/N/2;
console.log(JSON.stringify({angles:[lo,hi],N,minSampleM:min,angularSlackM:slack,conservativeClearanceM:min-slack}));
if(min-slack<=.0002)process.exitCode=1;
