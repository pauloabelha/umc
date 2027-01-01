# Component contracts

A component declares a boundary. Its definition can be shared. Every occurrence in a run has its own state. A parent sees the ports of its children, so the same wiring operations work on a rocker, an RF-bit and an entire register.

## Follow a request

Run this example from the repository root with Node in module mode.

```js
import {Component} from './src/component.js';
import {rfBit} from './research/vtech/lab/booklet/library/rf-bit.mjs';
import {VTechBuilder} from './research/vtech/lab/booklet/library/physical-plan.mjs';
import {portFields} from './research/vtech/lab/booklet/controls.mjs';

const bit = rfBit(1, 0);
const kit = new VTechBuilder(bit);
const view = Component.describe(bit);
const fields = portFields(bit);
const program = Component.compile(bit);
const session = kit.semantic();
const read = session.run({READ: [{id: 'call', material: 'C'}]});
console.log(view.inputs, fields[0].options, program.inputs.READ, read.outputs.R1);
```

The caller receives its original marble on R1. A second READ can change the internal poses again while preserving the stored digit. Inspect the live state through the session. Construct another session for an independent experiment.

## One definition, several uses

| Operation | Contract | Implementation |
| --- | --- | --- |
| Define | `Component.leaf` declares a contact rule. `Component.compose` links children and exposes ports. `new Component` defines an installable primitive with frames, semantic passage and physical implementation. | [Component](src/component.js), [ports](src/ports.js), [assembly](src/assembly.js) |
| Place | An instance owns an ID and transform. A circuit checks mating frames, routes and scale. `circuit.contract()` projects its original instances onto the recursive definition. | [Circuit](src/circuit.js), [projection](src/circuit-contract.js) |
| Inspect | `Component.describe(x)` exposes ports, state description, controls, presentation and capabilities. Reading the boundary of a lazy definition leaves its children unbuilt. Reading children, level or wiring can expand it. | [Inspector](research/vtech/lab/booklet/component-page.mjs), [controls](research/vtech/lab/booklet/controls.mjs) |
| Compile | `Component.compile(root)` maps each public port to a leaf slot and socket. Only internal connections become links. The optimizer can keep selected subtrees opaque. | [Topology](src/topology.js), [optimizer](src/optimizer.js) |
| Execute | `kit.semantic()` owns ideal state. `kit.timed(model)` binds a finite relation per leaf. `kit.physics()` requires placed parts or an explicit installation backend. | [Builder](research/vtech/lab/booklet/library/physical-plan.mjs), [mechanics](src/mechanics/README.md) |
| Observe | The simulator separates integration, crossing detection, session lifetime and presentation. The booklet projects the same definition into diagrams, controls and tables. | [Sampler](src/simulator/physical-sampler.js), [observer](src/simulator/physical-observer.js), [sessions](src/simulator/session.js), [tables](research/vtech/lab/booklet/library/table.mjs) |

The protocol is structural. Existing factories and placed components retain their own implementations. Use `Component.interpret(root, {leaf, assembly})` to add a tree interpretation. An interpreter sees the whole occurrence path as an array. IDs need only be unique among siblings. A slash inside one ID is ordinary data.

## Invariants to preserve

- One local emission has one destination. Splits, storage, sorting and merges require explicit mechanisms. An alias adds zero distance and zero time.
- An ideal leaf accounts for each incoming or retained marble exactly once. Each noncommuting simultaneous contact requires a schedule. An arrival in a timed model carries velocity and spin as well as position and material.
- A timed assembly admits arrivals according to the readiness of the leaf they reach. Regrouping a pipeline cannot turn its enclosing box into a shared lock. Model physical coupling explicitly when independent leaves would be unsound.
- Only immutable definitions and their derived plans are shared. Keep metadata stable after publication. Create fresh sessions, queues, observers and physical worlds for each run. A placement capability describes the available implementation. Qualification requires separate evidence.
- A custom installation must preserve ID, inlet and outlet order, and the accepted types per port. The builder disposes rejected installations. A missing profile or placement remains an explicit error.
- The UI reads the current state directly. It enumerates possible states only when a table is requested. An M row requires a declared material-independent rule and matching observations for B and C.

## Extend the system

1. Declare the ports and transition once. For an installable part provide frames, evidence, geometry and dynamics. A simple path can declare its release point, speed, clearance and timeout in `fixture`. See the [renamed-port experiment](tests/catalog-components.test.js).
2. Wire components with [series, parallel, feedback or wire](src/wiring.js). Use `Component.compose` when you want precise external names. Load a closed ideal circuit with `Component.startAt`.
3. Supply a timed profile only where the input domain and transfer rule are known. The [RF integration test](tests/component-contract.test.js) uses a synthetic clock to test routing and retained state. Its times have no hardware interpretation.
4. Add presentation metadata, a probe for any special state projection, and a catalog entry if the experiment should appear in navigation. Verify the public result, state, re-entry and the response to invalid inputs.
5. Use `npm test`, `npm run build`, and the [browser checks](README.md#run-locally). Run `node research/vtech/lab/booklet/library/test-tables.mjs` for recursive table checks.

For a parallel search, run `node research/vtech/lab/booklet/rf-height-study/bench.mjs 4 250`. Each worker prepares one model. It scans independent rows at 250 μm spacing and returns counts and best layouts. The benchmark compares all row results against sequential execution and includes pool creation and shutdown. It measures the height constraint alone.
