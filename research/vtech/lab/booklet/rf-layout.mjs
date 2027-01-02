// Coordinates match editions/2026-12-29/rf_art.py. Heights are unassigned.
// The Component, never this layout, supplies the edges.
const rf = {
  height: 217, boxes: {J:[91,78,65,79], X:[186,59,91,142], Y:[316,59,94,105]},
  pins: {'RF.READ':[55,140], 'RF.FLIP':[55,184], 'RF.Done':[449,184], 'RF.R0':[449,112], 'RF.R1':[449,144],
    'J.right':[91,112], 'J.left':[91,140], 'J.out':[156,126],
    'X.S':[186,126], 'X.L':[186,184], 'X.0':[277,112], 'X.1':[277,144], 'X.Lexit':[277,184],
    'Y.S':[316,112], 'Y.L':[316,144], 'Y.0':[410,112], 'Y.1':[410,144], 'Y.Lexit':[363,59]},
  via: {'Y.Lexit':[[363,34],[69,34],[69,112]]},
};
const guard = {
  height:245, boxes:{A:[75,38,108,195], B:[321,38,99,159], M:[216,95,74,74]},
  pins:{'Guard.in':[40,90], 'Guard.Zero':[457,90], 'Guard.Decremented':[401,216],
    'A.READ':[75,90], 'A.R0':[183,90], 'A.R1':[183,128], 'A.FLIP':[183,184], 'A.Done':[183,216],
    'B.READ':[321,90], 'B.R0':[420,90], 'B.R1':[420,128], 'B.FLIP':[420,164], 'B.Done':[321,146],
    'M.left':[216,128], 'M.right':[290,146], 'M.out':[249,169]},
  via:{'B.R1':[[451,128],[451,164]], 'M.out':[[249,184]]},
};
const reverse = {
  height:364, boxes:{J:[56,48,71,96], T:[161,48,90,263], P:[284,48,83,162], K:[393,107,66,93], Q:[284,226,83,123]},
  pins:{'Shared.L':[35,99], 'Shared.S':[478,164], 'Shared.Lexit':[437,99], 'Shared.0':[124,246], 'Shared.1':[124,289],
    'J.left':[56,99], 'J.out':[127,99], 'J.right':[85,144], 'T.FLIP':[161,99], 'T.Done':[251,99],
    'T.READ':[251,267], 'T.R0':[161,246], 'T.R1':[161,289], 'P.READ':[284,99], 'P.R0':[367,99],
    'P.R1':[367,143], 'P.FLIP':[367,184], 'P.Done':[307,210], 'K.right':[393,143], 'K.left':[459,164],
    'K.out':[393,184], 'Q.FLIP':[367,267], 'Q.Done':[367,303], 'Q.READ':[367,331], 'Q.R0':[284,267], 'Q.R1':[284,331]},
  via:{'P.Done':[[307,218],[396,218],[396,267]], 'Q.Done':[[396,303],[396,331]], 'Q.R1':[[85,331]]},
};
export function wiringLayout(node) {
  const l = node.presentation?.wiring ?? {RF:rf, Guard:guard, Shared:reverse}[node.id];
  if (!l) throw Error('No booklet layout for '+node.id);
  const used = new Set();
  const edges = node.wires.map(({from,to}) => {
    used.add(from); used.add(to);
    const points = [l.pins[from], ...(l.via[from]??[]), l.pins[to]];
    if (points.some(p=>!p) || points.slice(1).some(([x,y],i)=>x!==points[i][0]&&y!==points[i][1]))
      throw Error('Missing or nonorthogonal booklet route '+from+' → '+to);
    return {from,to,points};
  });
  if (used.size!==Object.keys(l.pins).length || node.children.some(c=>!l.boxes[c.id]))
    throw Error('Layout and component differ');
  return {...l,edges};
}
