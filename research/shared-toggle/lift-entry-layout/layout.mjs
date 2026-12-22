// SI dimensions from lift-tray-capture/capture.mjs and lift-link-dock/probe.mjs.
// xyz centers and positive half-extents. Every rotation is about world X.
const box=(id,p,half,q=0)=>({id,p,half,q});
const signs=[-1,1];
export const hinge=[0,.032,-.012];
export function intake({trimFloor=false,trimRails=false,trimSides=false}={}) {
  const lip=trimFloor ? .0005 : 0;
  const top=trimRails ? .001 : 0;
  const wall=trimSides ? .0005 : 0;
  return {
    feed:[[-.052,.037],[.011,.020]].map(([z,half],i)=>
      box('feed-floor-'+i,[0,-.003-.11*(z+.012),z],[.023,.003,half],.11))
      .concat(signs.map(x=>box('feed-rail-'+x,[x*.022,.009-top/2,-.028],[.002,.022-top/2,.060]))),
    tray:[
      box('tray-floor',[0,-.008,.065+lip/2],[.019,.003,.034-lip/2]),
      ...signs.map(x=>box('tray-side-'+x,[x*.017,.010,.065+wall/2],[.002,.018,.034-wall/2])),
      box('tray-back',[0,.010,.098],[.019,.018,.002]),
    ],
  };
}
export const rotor=[
  box('blade',[0,-.015,0],[.019,.015,.002]),
  box('shaft',[0,0,0],[.058,.001,.001]),
  ...signs.flatMap(x=>[
    box('arm-'+x,[x*.035,.0075,0],[.0015,.0075,.001]),
    box('weight-'+x,[x*.035,.015,0],[.003,.003,.002]),
  ]),
];
// Exact x spans suffice for these unrotated-about-x side-only pairs.
export const sideSpans=[
  ['both-seats-left',-.039,-.031],['both-seats-right',.031,.039],
  ['follower',.051,.059],['rod',.053,.057],
];
export const axes=q=>[[1,0,0],[0,Math.cos(q),Math.sin(q)],[0,-Math.sin(q),Math.cos(q)]];
export const dot=(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2];
export const moved=(b,h)=>({...b,p:[b.p[0],b.p[1]+h,b.p[2]]});
export function rotated(b,q) {
  const [,y,z]=b.p, c=Math.cos(q), s=Math.sin(q);
  return {...b,q:q+b.q,p:[b.p[0],hinge[1]+y*c-z*s,hinge[2]+y*s+z*c]};
}
function radius(b,axis) {
  return axes(b.q).reduce((sum,u,i)=>sum+b.half[i]*Math.abs(dot(u,axis)),0);
}
export function separation(a,b) {
  const d=b.p.map((x,i)=>x-a.p[i]);
  const possible=axes(a.q).concat(axes(b.q).slice(1));
  return Math.max(...possible.map(axis=>Math.abs(dot(d,axis))-radius(a,axis)-radius(b,axis)));
}
export const rotationRadius=b=>Math.hypot(Math.abs(b.p[1])+b.half[1],Math.abs(b.p[2])+b.half[2]);
