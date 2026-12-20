import {first,second,third,shift} from './tier.mjs';
const u=.06,r=2*u, ballMass=.005,g=9.81;
const reader=[.09,.12,0]; // unchanged low-bit inlet physical datum
const crest=v=>v.map((x,i)=>x+[ -.18,.06,0][i]);
const fourth=third.map((x,i)=>x+shift[i]);
const [x,h,z]=crest(fourth), rx=reader[0],rh=reader[1],rz=reader[2];
// Hypothetical level-plane rectilinear route rounded with 3 quarter
// bends: W -> S -> E -> N. South segment between first two turns is r.
const south=r,east=rx-r-x,north=rz-z+r+south;
if([south,east,north].some(length=>length<=0))throw Error('return routing sketch changed');
const turns=3*Math.PI*r/2,length=south+east+north+turns;
const availableHead=h-rh;
console.log(JSON.stringify({
 reader,tiers:[first,second,third,fourth].map(crest),thirdShortfall:rh-crest(third)[1],
 minimumUnobstructedPlanarDistance:Math.hypot(rx-x,rz-z),roundedRoute:{r,south,east,north,turns,length},
 availableHead,averageGrade:availableHead/length,
 recoverablePotentialJ:ballMass*g*availableHead,
 hypotheticalSingleLift:{rise:4*u,headAfterRise:first[1]+4*u-rh}
},null,2));
