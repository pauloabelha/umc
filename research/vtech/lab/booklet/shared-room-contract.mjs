// Exact component/connection inventory derived from the canonical room net.
// Only semantic refinement is asserted; no physical placement is synthesized.
import {elaborateRoom, roomParts, roomEdges} from '../../papers/umc-course/engine/room-topology.mjs';
const template = elaborateRoom();
export const sharedRoomInventory = Object.freeze({
  core: roomParts.length,
  rockers: roomParts.filter((x) => x.role.endsWith('lever')).length,
  barrels: roomParts.filter((x) => x.role === 'barrel').length,
  sorters: roomParts.filter((x) => x.role === 'sorter').length,
  merges: template.pieces.filter((x) => x.role === 'merge').length,
  connections: template.routes.length,
  logicalEdges: roomEdges.length,
  stockFit: template.stockFit,
  parts: roomParts.map((x) => ({...x, candidate: x.role.endsWith('lever') ? 'M-08' : x.stock})),
});
