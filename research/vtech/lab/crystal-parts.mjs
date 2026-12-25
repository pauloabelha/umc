// Static stock-inspired projection of the *seven real model sites* per S/L.
// Meshes are display silhouettes, NOT stock CAD, not routed geometry.
// Each native site has one stable ID: idealSwitchId * 7 + roleIndex.
// Stock references derive from catalog.mjs and lab/physics.mjs.
import {STOCK,colors} from './catalog.mjs';
export const roleParts=Object.freeze([
 {id:'barrel',label:'B · Tipping barrel',kind:'barrel',stock:'M-18',x:1,z:0},
 {id:'sorter',label:'X · Material sorter',kind:'sorter',stock:'M-56',x:1,z:1},
 {id:'control-phase',label:'C · Control lever',kind:'lever',stock:null,x:0,z:1},
 {id:'helper-phase',label:'H · Helper lever',kind:'lever',stock:null,x:2,z:1},
 {id:'mouth',label:'D · Data lever',kind:'lever',stock:null,x:1,z:2},
 {id:'arm0',label:'S₀ · Left sorter',kind:'sorter',stock:'M-56',x:0,z:2},
 {id:'arm1',label:'S₁ · Right sorter',kind:'sorter',stock:'M-56',x:2,z:2}
].map(Object.freeze));
export function nativeId(room,role){if(!Number.isInteger(room)||room<0||!Number.isInteger(role)||role<0||role>=7)throw Error('Bad native ID');return room*7+role;}
export function decodeNative(id,n){if(!Number.isInteger(id)||id<0||id>=n*7)return null;return {room:Math.floor(id/7),role:id%7};}
export const roleIndex=(p,who)=>roleParts.findIndex(r=>r.id===(p==='phase'?who+'-phase':p));
export const partSource=r=>r.stock?STOCK[r.stock].source:'Model lever; stock mapping unqualified';
export const partColor=(r,bit=0)=>r.stock?colors[STOCK[r.stock].color]:(bit?'#2563EB':'#E2E8F0');
// Simplified static forms preserve stock family / role, not measured shape.
// Box tuple: center x,y,z, dimensions x,y,z; optional roll.
export const partBoxes=Object.freeze({
 barrel:[ [0,-.045,0,.82,.12,.47],[-.03,.10,-.22,.76,.26,.08],[-.03,.10,.22,.76,.26,.08],[.39,.10,0,.08,.24,.46],[0,-.20,0,.31,.18,.35] ],
 sorter:[ [0,.08,0,.88,.09,.42,-.22],[0,.16,-.20,.88,.11,.055,-.22],[0,.16,.20,.88,.11,.055,-.22],[-.44,-.02,0,.15,.25,.48],[.44,-.20,0,.15,.25,.48] ],
 lever:[ [0,-.15,0,.31,.24,.32],[0,.04,0,.83,.12,.37,.18],[-.34,.11,0,.16,.20,.37],[.36,-.03,0,.12,.20,.37] ]
});
