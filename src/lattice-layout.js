// Geometry-free semantic coordinates. Geometry and physical poses stay in
// Component.physical; Composition already stores the recursive child tree.
const dirs={west:[-1,0,0],east:[1,0,0],down:[0,-1,0],up:[0,1,0],north:[0,0,-1],south:[0,0,1]};
const nextFace={west:'south',south:'east',east:'north',north:'west',up:'up',down:'down'};
const same=(a,b)=>a.every((x,i)=>x===b[i]);
const turnsOf=n=>((n%4)+4)%4;

export function placeCell(cell, origin, turns) {
  let [x,y,z]=cell;
  for(let n=turnsOf(turns);n>0;n--) [x,z]=[z,-x-1];
  return [x+origin[0],y+origin[1],z+origin[2]];
}

export function placeFace(face, turns) {
  for(let n=turnsOf(turns);n>0;n--) face=nextFace[face];
  return face;
}

export function adjacentCell({cell,face}) {
  return cell.map((v,i)=>v+dirs[face][i]);
}

export function requireFaceMating(output,input) {
  const normal=dirs[output.face], other=dirs[input.face];
  if (!normal.every((delta,i)=>delta===-other[i] && output.cell[i]+delta===input.cell[i]))
    throw new Error('Discrete port faces must mate');
}

export function compileCellLayout(size,physicalPorts,cellPorts={},cellRoutes={}) {
  const inside=cell=>Array.isArray(cell)&&cell.length===3&&
    cell.every((n,i)=>Number.isSafeInteger(n)&&n>=0&&n<size[i]);
  for(const [name,p] of Object.entries(cellPorts)) {
    if(!inside(p.cell)||!Object.hasOwn(dirs,p.face)||!physicalPorts[name]||
      !same(dirs[p.face],physicalPorts[name].normal)||
      inside(p.cell.map((x,i)=>x+dirs[p.face][i]))) throw new Error('Invalid whole-cell port');
  }
  const routes={};
  for(const [id,{input,output,stages}] of Object.entries(cellRoutes)) {
    if(!/^[a-zA-Z0-9_-]+$/.test(id)||physicalPorts[input]?.direction!=='input'||!cellPorts[input]||
      physicalPorts[output]?.direction!=='output'||!cellPorts[output]||!stages.length||
      !same(cellPorts[input].cell,stages[0].cell)||!same(cellPorts[output].cell,stages.at(-1).cell))
      throw new Error('Cell route must join its declared faces');
    let total=0, previous;
    const steps=stages.map(({cell,ticks})=>{
      if(!inside(cell)||!Number.isSafeInteger(ticks)||ticks<=0||
        (previous&&cell.reduce((s,v,i)=>s+Math.abs(v-previous[i]),0)!==1))
        throw new Error('Invalid timed cell stage');
      previous=cell;
      const startTick=total;
      total+=ticks;
      if(!Number.isSafeInteger(total)) throw new Error('Cell route is too long');
      return {cell,startTick};
    });
    Object.defineProperty(routes,id,{value:{input,output,total,steps},enumerable:true});
  }
  return routes;
}

export function locateRouteCell(route,time,startsAt,travelDuration) {
  if (!route) return null;
  let low=0,high=route.steps.length;
  while(low<high) {
    const mid=Math.floor((low+high)/2);
    const boundary=startsAt+travelDuration*(route.steps[mid].startTick/route.total);
    if(boundary<=time) low=mid+1; else high=mid;
  }
  return [...route.steps[Math.max(0,low-1)].cell];
}

export function validateFixtureScale(cellSide,marbleDiameter) {
  if (!Number.isFinite(cellSide)||!Number.isFinite(marbleDiameter)||marbleDiameter<=0||cellSide<=marbleDiameter)
    throw new Error('Physical cell side must exceed marble diameter');
}
