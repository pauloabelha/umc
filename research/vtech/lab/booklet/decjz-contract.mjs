// Direct two-bit DECJZ. The actual course source owns the immutable wires.
// This inventory counts semantic components, not fitted stock assemblies.
import {initial, NORMAL, ZERO_OR_WRAP} from '../../papers/umc-course/primitives/two-bit.mjs';
import {LeafNet} from './audit/leaf-net.mjs';
import {sharedRoomInventory} from './shared-room-contract.mjs';

export const decjzConnections = Array.from(initial('decjz', 0).wire, (to, i) => ({
  from: {site: (i / 3) | 0, channel: i % 3},
  to: to < 0 ? {terminal: to} : {site: to >> 1, entry: to & 1 ? 'Blind' : 'Branch'},
}));
export const decjzInventory = Object.freeze({
  rooms: 2,
  rockers: 2 * sharedRoomInventory.rockers,
  barrels: 2 * sharedRoomInventory.barrels,
  sorters: 2 * sharedRoomInventory.sorters,
  merges: 2 * sharedRoomInventory.merges,
  internalRoomRoutes: 2 * sharedRoomInventory.connections,
  boardConnections: decjzConnections.length,
  interRoom: decjzConnections.filter((x) => x.to.site !== undefined).length,
  terminal: decjzConnections.filter((x) => x.to.terminal !== undefined).length,
  stockFit: false,
});
// Admit exactly one new control token at either public exit of this board.
// First-exit helper debt is retained, not reset. The existing native
// scheduler settles it through actual idle or active room contacts.
// This is a semantic boundary, NOT a physical reinjection mechanism.
export class ReusableDECJZNet extends LeafNet {
  admit() {
    if (this.cursor !== NORMAL && this.cursor !== ZERO_OR_WRAP)
      throw Error('DECJZ marble has not reached a public exit');
    this.balance();
    this.cursor = initial('decjz', 0).entry;
  }
}
