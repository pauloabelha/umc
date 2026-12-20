// Discrete research model. No physical coordinates or scale.
const directions={
  west:[-1,0,0],east:[1,0,0],down:[0,-1,0],up:[0,1,0],
  north:[0,0,-1],south:[0,0,1]
};
const opposite={west:'east',east:'west',down:'up',up:'down',north:'south',south:'north'};
const nextFace={west:'south',south:'east',east:'north',north:'west',up:'up',down:'down'};
const adjacent=(cell,face)=>cell.map((x,i)=>x+directions[face][i]);
const equal=(a,b)=>a.every((x,i)=>x===b[i]);
const cellIndex=a=>Array.isArray(a)&&a.length===3&&a.every(Number.isSafeInteger);

export function validatePort(port,cells) {
  if (!cellIndex(port.cell)||!Object.hasOwn(directions,port.face)||
      !['in','out'].includes(port.role)||
      !cells.some(cell=>equal(cell,port.cell))||
      cells.some(cell=>equal(cell,adjacent(port.cell,port.face)))) {
    throw new Error('Port must name an exposed face of an occupied whole cell');
  }
}

export function placePort(port,origin,turns=0) {
  if (!cellIndex(origin)||!Number.isSafeInteger(turns)) throw new Error('Invalid lattice placement');
  let {cell:[x,y,z],face,role}=port;
  for(let n=((turns%4)+4)%4;n>0;n--) {
    // Positive yaw: (x,z) → (z,−x) on vertices; a cube's lower corner
    // in the negative direction comes from its opposite side.
    [x,z]=[z,-x-1];
    face=nextFace[face];
  }
  return {cell:[x+origin[0],y+origin[1],z+origin[2]],face,role};
}

export function mate(out,input) {
  return out.role==='out'&&input.role==='in'&&opposite[out.face]===input.face&&
    equal(adjacent(out.cell,out.face),input.cell);
}
