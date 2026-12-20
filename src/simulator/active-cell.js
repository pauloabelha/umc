// Physical samples are already in world coordinates. This does not detect
// a port crossing or establish that the ball fits entirely in the cell.
export function sampledCenterCell(position,worldCellSide) {
  if(!Number.isFinite(worldCellSide)||worldCellSide<=0||
    !Array.isArray(position)||position.length!==3||!position.every(Number.isFinite)) return null;
  return position.map(x=>Math.floor(x/worldCellSide));
}
