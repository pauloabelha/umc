# Executable booklet components

The repository contract lives in [assembly.js](../../../../../src/assembly.js).
A node has a stable ID, named input and output sockets, a state description,
a local transition, geometry provenance and physical limits. Leaves own
their transition. Composites own child instances and directed wires. Each
connected inlet has one source. Multiple incoming paths require a Merge.
The public boundary aliases child sockets without adding a round.
A child ID is local to its parent. `Component.boundaryAliases(side)`
returns occurrence paths (arrays of IDs), the local port and the public
port, without following internal wires. The current connected-physics
observer emits globally scoped part IDs instead of paths; its adapter
checks uniqueness across the entire installed tree before admitting a
marble. This narrower physical naming requirement is not a restriction
on the semantic Component algebra.

```js
import {describe} from './index.mjs';

const barrel = describe(null, 'barrel');
const B = {id: 'resident', material: 'B'};
const C = {id: 'visitor', material: 'C'};
const first = barrel.step({in: [B]});                // tray waits
const pair = barrel.step({in: [C]}, first.state);    // both enter receiver
const exit = barrel.step({}, pair.state);            // exit.outputs.out
```

Every VTech socket accepts collections of B and C marbles, including an
empty collection. The token ID distinguishes two marbles of the same
material. The local transition can be partial. For example, an equal-material
pair has no studied Barrel rule. Concurrent arrivals at an order-dependent
leaf require a schedule of token IDs. A schedule orders those contacts
within the round and leaves connectivity unchanged.

Each call returns the next retained state, output collections, leaf events
and traversed wires. It advances each visitor by one leaf. Queued contacts
survive in the returned state, including returns through nested composites.
A logical round has no duration in seconds. A public exit can precede
readiness. Continue empty rounds until ready or until the chosen observation
of a circulating loop. A waiting tray can receive its partner. A disconnected
outlet, duplicate token, unaccounted marble or unsupported arrival raises an
error. The execution cut option names a wire ID or its source socket.

- [index.mjs](index.mjs) projects the existing placed circuit or loaded UMC
  graph. Compilation is used only for program lessons.
- [device.mjs](device.mjs) shares the actual Merge, Barrel and separator
  fixtures with the scheduled leaf runner.
- [room.mjs](room.mjs) expands the room topology. The data and phase levers
  invoke the original M-08 transition. At merge4 it is the marble's material
  that survives. The separator after D directs C out and B back into the
  room. No operation label reaches that separator.
- [powered.mjs](powered.mjs) inserts the four installed transport circuits
  into the room. [semantic.mjs](../shared-physics/semantic.mjs) places the
  resident B through the actual setup inlet and exposes discrete occupied
  leaf IDs. The same initial transforms give both views their placement.
  Mechanical success requires independent contact runs.

Run the checks from the booklet directory.

```sh
node library/test.mjs --programs
node library/test-powered.mjs | cmp - library/powered.jsonl
node library/test-powered.mjs compact | cmp - compact-room/semantic.jsonl
node returns/helper-test.mjs semantic
```

The powered comparison checks every installed leaf ID and cuts each wire.
For all four combinations of inlet and starting bit it checks the full
quiescent child state, the empty queues, the identity of the returning
helper and the control output. The next request uses the same live state.
The two installations may settle at different rounds.
Its receipt records zero-based control exit and settlement rounds. See the
[H route protocol](../returns/helper-protocol.md) for independent contact
observations and [room protocol](../shared-physics/PROTOCOL.md) for the
combined world.

## Connection and construction

For a set of inlets I and outlets O, let M be identified marbles with
material B or C. The partial transition takes a state and one finite
collection of M per inlet. It produces the next state and one finite
collection per outlet. For noncommuting arrivals it also takes their
order. A composite state contains all child states and the collections
in transit. Every marble is accounted for at a socket, in a mechanism
or at an exit. Physical velocity and time belong to a separate model.

[Parallel, series, partial wiring and feedback](../../../../../src/wiring.js)
use the same named interfaces. Full series composition requires a bijection.
Partial wiring exposes the unmatched ports. An outlet can feed one inlet.
A wire has no length. In the mechanical model its frames must coincide,
with opposite normals. In the cube model a downward mouth feeds an upward
mouth exactly one cell below it. Any additional travel needs a part.
[Height constraints](../../../../../src/height.js) propagate through
nested aliases. A closed circuit with net nonzero rise is inconsistent.
An unknown height leaves the corresponding connection open.

The generic interpreter visits the tree with a supplied backend. The
[VTech backend](vtech.mjs) supplies catalogue profiles. The
[construction checker](../../../../../src/construction.js) uses integer
coordinates in x, height, z order. Displays use width × depth × height.
Each elevated foot needs an uninterrupted stack down to the base. Every
level consumes an identified 1 × 1 × 1 cube. Blue B-01, orange B-02,
gray B-03 and red B-05 come from the [catalogue](../../catalog.mjs).
Removing one cube, using it twice, overlapping another part or leaving it
unassigned invalidates the plan. Parent bounds include the mounted children.
A reserved envelope excludes other parts. Only known occupied cells count
as material. Missing footprints or sockets prevent construction approval.

| Part | Working constraint | Evidence still needed |
| --- | --- | --- |
| Bit M-08 | Reserve 4 × 3 × 3. The inlet faces up. Two proposed columns follow B6 and B8 in [steps 3-16 to 3-21](../../../../../references/vtech/ultimate-xl100e-build.pdf#page=11). Raising both by three levels takes six cubes and yields a six-level assembly. | Confirm the feet, overhang, moving clearance and inlet-to-outlet drop. The proposed two-level fall is excluded from height checks pending measurement. |
| M-09 | The [5423 guide](https://www.vtechtoys.com/assets/images/default/brands/marblerush/5423_UltimateSet_web_manual-01.pdf) suggests a three-level gain between supports at levels two and five in steps 1-1 to 1-3. | Check actual socket centers, tray and tandem clearance. The reference rises 60 mm over a 180 mm reach. The [single-wheel candidate](../compact/README.md) rises 180 mm over 300 mm. |
| T-08, T-15, T-12 | Use the fixed [free spans and descents](../compact/drops.mjs) inferred from the 5194 and 5423 grids. A placed shell can require more space than the route. | Measure profiles and clips. Earlier mechanism experiments retain their own SI geometry. |
| Other leaves | Use catalogue dimensions where available. [Model bounds](envelope.mjs) round the solver surfaces and rotating wheel sweep up to integral reservations at the model pitch, provisionally 60 mm for the compact loop and 40 mm by default. | Measure the stock pitch, bottom mounts, socket cells, shell and swept volume. The continuous experiments use their own dimensions. |

**Cubes** in a running model samples the existing contact surfaces.
**Try a support stack** in Bit edits a discrete construction proposal.
The latter does not move the bodies in a running experiment. The fixed
supports in the continuous solver still need complete discrete mounting
plans before a physical build can be claimed.

## Inspecting a component

The [transition table](table.mjs) uses the component's optional `probe`
declaration. The observer needs no catalogue entry. A binary leaf declares
`binary`. A composite inherits its children's bits or names the copies of
each public digit in `digits`, least significant first. A single marble
store names its owning leaf with `store`. Undeclared state stays at its
supplied initial value. No field supplies an outcome.

A `request` selects the material for the usual operation. The table still
tests both B and C at each inlet, including empty and simultaneous cases.
A closed component can name an internal loading socket and the sockets
that complete a lap. Large programs use a one-round observation from their
loaded state. The same interpreter steps every case.

In **Semantics → Live**, set a material or ∅ for each inlet. **Step**
advances one round. **Run** continues through at most 512 rounds. Expand
**Leaf contacts** on a composite to see the latest action's first 128
contacts, including round, socket, marble identity and any emissions.
Each inspector owns an independent session. Resetting it leaves the main
simulation unchanged.
