# Compositional mechanical contracts

The existing Component and Assembly remain the source of component
identities, ports, state and wiring. Their semantic transition describes
what a request computes. The existing physical implementation produces
the geometry and drives for Rapier. A third layer, a mechanical transfer
**contract**, summarizes admissible observed motion without running Rapier.

```text
semantic(S, inlet, marble) -> (S', emissions)
physicalContract(P, timedArrival) -> relation of
    (P', timedEmissions[], readyTime) or explicit failure
observe(P) -> S
compose(children, wires) -> Component
```

The physical state includes retained marbles and mechanism state. The
arrival/emission includes material, position, velocity and spin in a
common world frame; the time is explicit. A barrel can return zero
emissions while retaining the first marble, then emit two when another
arrives. Its state cannot be erased at the component boundary.
A certifying implementation must establish a nonempty admissible input
domain, existence, output containment, observation consistency and
readiness for all admissible outcomes, including failures. A test is
not such a certificate.

## Bind and execute

Start from the [Component definition](../../COMPONENTS.md). Call
`root.timed(model, {maxEvents, maxBranches})` or
`compileMechanics(root, model, options)`. Both use the same compiled
boundary and return a binding with `initialState()`, `plan`, `run` and `step`.

- `model.profile(node, path)` may supply a complete provider at any depth.
  A hit skips the entire subtree, including the root if applicable. Returning
  `undefined` delegates. Without a custom leaf resolver the compiler then
  consults the component's optional `transfer(view, placement)` factory.
  `node.timed()` uses these declared profiles. Supply
  `node.timed({handoff})` to connect them. Each occurrence has separate state.
  The first selected profile owns the readiness and coupling of its contents.
- `model.leaf(node, path)` returns `{initialState, transition}`. The first
  function creates fresh state. The second takes local state and one
  `{port, time, marble}` arrival. It returns a finite array of
  `{state, readyAt, outputs}` records or explicit `{status: 'failed', reason}`
  outcomes. An empty array means inadmissible. Each output has its own port,
  time and marble. Providers must treat all input objects as immutable.
- `model.handoff(wire, path)` returns a function mapping an emission to an
  arrival with strictly later time. The compiled link supplies the destination.
  Public port aliases never call a handoff.
- `binding.run(snapshot, arrivals)` returns one snapshot per alternative.
  Use a ready snapshot for a new call. Resume a running snapshot on the
  same binding with `binding.run(snapshot)`. Its pending slots are internal
  addresses. The trace and step count accumulate across pauses. Introducing
  new arrivals during a pause could change a simultaneous contact set and
  is rejected. Failed, inadmissible and unsupported-overlap outcomes are
  terminal. The single-arrival `step` adapter throws on incomplete exploration.
- `maxEvents` limits contacts per branch per call. `maxBranches` bounds the
  number of alternatives explored in one call, including the first branch.
  Exceeding that bound throws. Results depend on the supplied time values,
  with exact equality on JavaScript numbers for simultaneous events.

## Source modules

- [provider.js](provider.js) checks local input, timing, failure and emission
  contracts. [contract.js](contract.js) binds a complete tree. Existing callers
  can still use `bindAssembly` bottom-up, including previously compiled children.
- [network.js](network.js) schedules atomic providers on a heap. It copies
  branch state only at a fork. Same-time arrivals at distinct leaves use
  canonical slot order. Multiple arrivals at one leaf, or a busy leaf, produce
  `unsupported-overlap`. Independent interactions require disjoint physical
  envelopes. The event engine cannot establish clearance.
- [batch.js](batch.js) evaluates independent candidates in Node. Pass a local
  module URL exporting `prepare(config)` to `createBatch`. Prepare returns a
  candidate evaluator. Choose zero workers for local execution. Await
  `pool.map(items)` for ordered results and `pool.close()` in a finally block.
  Worker inputs and outputs must support structured cloning. See the
  [RF benchmark](../../research/vtech/lab/booklet/rf-height-study/bench.mjs).
- `transport.js`: deterministic partial scalar transfer, with fast closed
  form for additive contracts measured as energy head (kinetic energy
  divided by mg). For pairs (gain, admissible interval), composition has
  gain a+b and domain [max(L_a,L_b-a), min(U_a,U_b-a)]. Thus composition
  is associative as a partial function. Empty intervals reject. This
  captures prefix stalls and upper capture bounds, not only total slope.
  Nonadditive models can use the general transfer interface; branching
  and storage use the timed physical contract, not an energy-only map.
  `headEnvelope` propagates an input range and reports the worst margin
  to either bound. It does not declare empirically fitted bounds sound.
- `height-plan.js`: relative port elevations of components plus component
  translations are vertex potentials. This gives a cheap necessary
  lower bound on powered lift count for a closed walk. Use positive
  geometric reserve and minSlack to choose layouts before detailed
  contact simulation. These calculations are on supplied model geometry,
  with ordinary floating point, not interval-certified hardware bounds.

## Qualification workflow

1. Reuse the canonical, source-pinned leaf part and its real inlet/outlet
   frames. Declare its input state, marble type, positions, velocities,
   spin, temperature/geometry/model tolerances and allowable schedules.
2. Sample a predeclared development grid; observe outputs, state,
   readiness, escape/jam, and full trace without forwarding by magic.
   Record versioned raw observations, including failures. Calibrate
   conservative candidate domains and outgoing sets, including upper
   speed limits; keep held-out points independent. A sample envelope
   is not a certified enclosure.
3. For serial routes, compose those domains/ranges and reject candidates
   with impossible ports or energy. For branch/stateful paths, use the
   actual semantic trace and timed physical outcomes. Reuse qualified
   component profiles across the compiler search; independent layouts
   can be tested in parallel. Unknown profiles remain obligations.
4. Apply interval/validated dynamics and hardware measurements before
   treating a contract as universal. Rerun survivors through real
   dynamics and compare all observed events and ready state.

First coupons: [model calibration](../../research/vtech/lab/mechanics-calibration/README.md)
and [RF height study](../../research/vtech/lab/booklet/rf-height-study/README.md).
