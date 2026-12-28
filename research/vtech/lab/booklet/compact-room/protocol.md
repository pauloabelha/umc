# Shared bit · four shorter returns

Choose the 19-wheel installation. Set D to either value. Choose **Prepare** to put B in the helper mouth (h). Use **Inlet** and **Run** to release C successively at L, L, S, S. Predict which tunnel the helper takes. L uses B to flip D and returns C through the same exit both times. S sends C through D and reveals its new value. Both phase rockers should finish at 1, B back in the tray. A new C is admitted only after the room settles. Remove H-lift1 and C still exits, but B falls and the next call is blocked.

[Wiring](bank.mjs) · [Component contracts](../library/powered.mjs) · [Contacts](trim.mjs) · [Observer](../shared-physics/room.mjs) · [Semantic receipts](semantic.jsonl) · [Rapier receipts](physics.jsonl.gz)

| From | To | Carrier | Wheels | Pitch drop | Net rise | Leaves |
|---|---|---|---:|---|---:|---:|
| C.return | merge0 right | C | 4 | none | 720 mm | 11 |
| S0.helper | merge1 right | B | 6 | T-08, one | 1,020 mm | 18 |
| S1.helper | merge3 right | B | 5 | T-15, two | 775.4 mm | 13 |
| H.return | merge1 left | B | 4 | none | 710.8 mm | 12 |

The four returns have no logical memory. Each leaf sends its incoming marble unchanged from in to out. The shafts keep turning in simulated time. A helper and a control can be returning simultaneously, so the routes stay separate. These 54 leaves and the existing 29 room leaves use the same IDs in both views.

## Design and validation

Use the [screened wheel](../compact/wheel-protocol.md) at the center of its passing range. The trial pitch is 60 mm, rise 180 mm, reach 300 mm, rotor diameter 314 mm, period 8 s. Stagger S0 outward by 180 mm because the two launches are only 198 mm apart. C's four lifts and S0's six with a one-pitch descent fix the stack spacing at 132.0013 mm and the second offset at 19.4026 mm. The core still uses its original 40 mm fixture units. Proposed 60 mm long collars taper the channel from 60 to 35 mm with 12.5 mm lateral shift. S1 and H take up the remaining 4.6 and 9.2 mm drops there. These are custom adapters.

[Exploratory records](pilots.jsonl.gz) preserve 42 earlier worlds. Pilot 0 had untrimmed entrances and late drops. Pilot 1 moved the drops ahead of the lifts. Pilot 2 separated the C and H turns. Pilot 3 centered the upper mouths without tapers. Pilot 4 introduced four tapers and tried an alternate guided feed. The remaining rows screen that design with standard feed. These superseded geometries are diagnostic history, excluded from validation. A broader static check caught H's first rotor crossing a merge4 rail. Extend the H lead from 300 to 420 mm, miter the collector seams and shorten each T-17 receiving floor by its 0.663 mm overhang plus 0.01 mm clearance.

In the final fixture the [static check](screen.mjs) found zero triangle piercings between distinct transport leaves or between transport and the 173 core contact surfaces for either pose. This excludes within-core pairs and does not establish swept or housing clearance. Return collider extents at rest are about 1.71 × 4.16 × 1.30 m in width × depth × height. Stock fit, common pitch, visible mount points, cube supports, lip fit, real friction, motor torque and M-18 containment remain open. The assembly remains unqualified.

| Fixed geometry, no in-word reset | Result |
|---|---|
| Semantic LLSSLS, both poses | 12/12 commands. All 125 severed wires interrupted a reachable transfer. |
| Rapier hLLSS | Both passed at 142147 and 142933 ticks. Repeated independently with identical logs. |
| Rapier hLLSS, hSSLLL, hSLSLSSLL, hSLSLL and hSSLLS, both poses | 5/10 entire words. 38/43 attempted commands passed. The first failure ends a word. |
| hL at shaft times 0, 0.27, 0.68 s × releases −0.5, 0, +0.5 mm × both poses | 16/18 passed. Only the middle phase survived all six. |
| hSSLLL at 0.17, 0.27 and 0.37 s, both poses | 1/6 entire words and 22/27 attempted commands passed. No robust phase range. |
| First lift removed separately on C, H, S0 and S1 | 4/4 escaped. The expected marble crossed the upstream exit and approached within 11.39, 21.97, 19.90 and 10.79 mm of the missing intake datum respectively. |

The five failed retained words reduce to three distinct escapes after merge3. B escapes at tick 74268 or 207892, C at 106337. The phase holdout also records a solitary C reaching H.data while B is still on S0. Leave the default phase at zero. The candidate cannot reliably rearm on arbitrary requests.

## Reproduce from the booklet directory

```sh
node library/test-powered.mjs compact
node compact-room/verify.mjs
node compact-room/pilot.mjs '{"bit":0,"word":"hLLSS"}'
node compact-room/verify.mjs --replay 0 14
node compact-room/verify.mjs --replay
```

The fast verifier rebuilds the two poses and compares each successful physical call with the executable leaf semantics, including crossings per marble, exits, state and readiness. Replay recomputes the numbered rows (zero-based) or all 38 with Rapier. Each compressed line carries inputs, four terminal residuals in metres, history, crossing ticks, material, positions in 40 mm fixture cells, velocities in m/s, spin in rad/s, preserved bits and failure cause. Time is 960 ticks/s. B weighs 2 g, C 4 g, diameter 21.6 mm. Use `node compact-room/pilot.mjs --all` to stream fresh JSON Lines.
