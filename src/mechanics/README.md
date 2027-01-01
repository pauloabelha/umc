# Compositional mechanical contracts (first version)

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

## Source modules

- `contract.js`: binds a local finite physical outcome relation to an
  existing Component instance or semantic Assembly node (no redeclared
  ports). `bindAssembly` derives child topology from the existing wires.
  No arbitrary implicit fan-out, hidden resets or preferred ordering
  of simultaneous arrivals. Explicitly unsupported overlap or running
  returns a diagnostic rather than passing. Independent interactions
  require disjoint physical envelopes; the event engine does not prove
  clearance. Strictly positive handoff times prevent unknown same-time
  arrivals from becoming an accidental schedule. Providers are pure and
  must supply appropriately validated finite outcomes. Infinite relations
  require certified enclosures; stock mechanics are not supplied here.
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
