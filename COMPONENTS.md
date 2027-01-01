# Component contracts

A component declares a boundary. Its definition can be shared. Every occurrence in a run has its own state. A parent sees the ports of its children, so the same wiring operations work on a rocker, an RF-bit and an entire register.

## Follow a request

Run this example from the repository root with Node in module mode.

```js
import {rfBit} from './research/vtech/lab/booklet/library/rf-bit.mjs'

const component = rfBit(1, 0)
const view = component.describe()
const plan = component.compile()
const session = component.semantic()
const read = session.run({READ: [{id: 'call', material: 'C'}]})
console.log(view.inputs, plan.inputs.READ, read.outputs.R1)

if (view.capabilities.physical) {
  const rig = await component.physics()
  try {
    const controls = component.admissions(rig)
    if (controls.canPrepare()) controls.prepare()
    rig.step()
    console.log(rig.snapshot())
  } finally {
    rig.dispose()
  }
}
```

The ideal run returns the original marble on R1. A second READ can change the internal poses while preserving the digit. The physical example opens an independent world and advances one preparation step. A caller can poll `controls.allowed()` and use `controls.send(port)` when the installation is ready. Devices that accept more than one material also accept `allowed(material)` and `send(port, material)`. Preparation may use a private inlet. It never adds that inlet to the public interface.

## One definition, several uses

| Operation | Contract | Implementation |
| --- | --- | --- |
| Define | `Component.leaf` declares a contact rule. `Component.compose` links children and exposes ports. `new Component` defines a primitive with port frames, a semantic passage and physical geometry. | [Component](src/component.js), [ports](src/ports.js), [assembly](src/assembly.js) |
| Place | A placement owns an ID and transform. A circuit checks mating frames, routes and scale. `circuit.contract()` projects its instances onto the recursive definition. | [Circuit](src/circuit.js), [projection](src/circuit-contract.js) |
| Inspect | `component.describe()` exposes ports, accepted materials, controls, presentation and capabilities. Reading ports leaves lazy children unbuilt. Reading wiring, levels or placement availability may expand them. | [Reflection](src/reflection.js), [controls](research/vtech/lab/booklet/controls.mjs) |
| Compile | `component.compile()` maps each public port to a leaf occurrence and socket. Only internal connections become links. Supply `{atomic}` to leave selected subtrees opaque. | [Topology](src/topology.js), [optimizer](src/optimizer.js) |
| Execute | `component.semantic()` creates a fresh ideal session. `component.timed(model)` binds a finite relation per leaf. `await component.physics()` opens a physical world. | [Protocol](src/protocol.js), [mechanics](src/mechanics/README.md), [installation](src/installation.js) |
| Observe | `component.transitionTable()` executes the interpreter on the declared probes. `component.render(host, {record})` displays a boundary and an optional row. Without a DOM the result is plain data. | [Tables](src/transition-table.js), [figure](src/component-figure.js), [inspector](research/vtech/lab/booklet/component-page.mjs) |

A physical world exposes `component`, `step()`, `snapshot()` and `dispose()`. A named release fixture can supply `drop` and `canDrop` for `component.admissions(rig)`. A world assembled directly from geometry accepts explicit initial conditions through `addMarble`. The caller owns the world and must release it even on an error.

A component may provide `install(component, options)` for a specific layout and `display(component, host, options)` for a dedicated view. Test `view.capabilities.installationView` before requesting `await component.render(host, {view: 'installation'})`. A caller can also pass `{renderer}` for its own projection. Catalog entries own chapter order, examples and editorial copy. A new part can be inspected without a catalog entry.

The protocol is structural. Existing factories and placed components retain their own implementations. Use `Component.interpret(root, {leaf, assembly})` to add a tree interpretation. An interpreter sees the whole occurrence path as an array. IDs need only be unique among siblings. A slash inside one ID is ordinary data.

## Invariants to preserve

- Ports default to B and C. Restrict a port with `inputTypes` or `outputTypes`. Every possible emission must be accepted by the connected inlet. An alias preserves the exact set. Eager assemblies infer aliases. A lazy builder must declare any restrictions at the public boundary.
- One local emission has one destination. Splits, storage, sorting and merges require explicit mechanisms. An alias adds zero distance and zero time.
- An ideal leaf accounts for each incoming or retained marble exactly once. Each noncommuting simultaneous contact requires a schedule. An arrival in a timed model carries velocity and spin as well as position and material.
- A timed assembly admits arrivals according to the readiness of the leaf they reach. Regrouping a pipeline cannot turn its enclosing box into a shared lock. Model physical coupling explicitly when independent leaves would be unsound.
- Only immutable definitions and their derived plans are shared. Keep metadata stable after publication. Create fresh sessions, queues, observers and physical worlds for each run. A placement capability describes the available implementation. Qualification requires separate evidence.
- A custom installation must preserve ID, inlet and outlet order, and the accepted types per port. The protocol disposes rejected installations. A parent needs its own installer or complete placement of its leaves. Two separately simulated children do not establish their physical connection. A missing profile or placement remains an explicit error.
- The UI reads the current state directly. It enumerates possible states only when a table is requested. An M row requires a declared material-independent rule and matching observations for B and C.

## Extend the system

1. Declare the ports and transition once. For an installable part provide frames, evidence, geometry and dynamics. A VTech mounting refers to an explicit `stockProfile`. Changing the label leaves that profile intact. A simple path can declare its release point, speed, clearance and timeout in `fixture`. See the [renamed-port experiment](tests/catalog-components.test.js).
2. Wire components with [series, parallel, feedback or wire](src/wiring.js). Use `Component.compose` when you want precise external names. Load a closed ideal circuit with `Component.startAt(root, {path, port}, token)`. Use the path array from `root.compile().leaves`. A short socket such as `q.in` must resolve uniquely.
3. Supply a timed profile only where the input domain and transfer rule are known. The [RF integration test](tests/component-contract.test.js) uses a synthetic clock to test routing and retained state. Its times have no hardware interpretation.
4. Add presentation metadata, a probe for any special state projection, and a catalog entry if the experiment should appear in navigation. Verify the public result, state, re-entry and the response to invalid inputs.
5. Use [the same client](tests/component-protocol.test.js) on a primitive, placement and composition. An expected refusal can raise `TransitionError`. Unexpected exceptions propagate through table generation.
6. Use `npm test`, `npm run build`, and the [browser checks](README.md#run-locally). Run `node research/vtech/lab/booklet/library/test-tables.mjs` for recursive table checks.

For a parallel search, run `node research/vtech/lab/booklet/rf-height-study/bench.mjs 4 250`. Each worker prepares one model. It scans independent rows at 250 μm spacing and returns counts and best layouts. The benchmark compares all row results against sequential execution and includes pool creation and shutdown. It measures the height constraint alone.
