# Shared Bit with eight powered wheels

**The original eight-wheel installation exposed a separator failure.** The [current installation](../separation/README.md) changes the passive receiver rim and the barrel balance. It completed 58 requests over ten uninterrupted sequences. The results below describe the earlier installation. In the [booklet](../README.md), choose Shared bit, start at 0 and prepare one normal marble B. Send one control marble C per request. Wait for readiness each time.

| Request | Marble that flips D | Expected exit of C |
| --- | --- | --- |
| Branch (S) | C | New D, either 0 or 1 |
| Blind (L) | B | Lexit |

Try `LLSS`. The exits are Lexit, Lexit, 1, 0. Now reset to 0 and try `SSLL`. On the last request, watch B take the lower catch at X. The earlier installation missed it.

## Why the returns can share wheels

The [planner](../../../../../src/return-planner.js) searches placement, height and grouping together. The [kit adapter](plan.mjs) supplies the socket positions, allowed joins, rise per wheel and lane constraints. It yields 225 assignments per starting pose before [clearance screening](screen.jsonl). The [installation](bank.mjs) uses the same [wiring](contract.mjs) for the contact model and physics.

| Outlets sharing a return | Why one bank works | Destination |
| --- | --- | --- |
| S0.helper and S1.helper | Only one sorter receives B after each flip. | Five wheels to merge2.right |
| C.return and H.return | C must reach the barrel before the second discharge can send B to H.return. | Three wheels to merge3.right |

The [Lean audit](proof.md) checks the ideal transitions and gives a seven-step witness in which C.return and a sorter return are occupied together. A bank reserved for one marble throughout its trip cannot serve both. Even at the lowest allowed receiver with no passive loss, the rises are 448.997 and 768.400 mm. Rounding each up in 180 mm steps gives 3 + 5. This minimum assumes the fixed core, catalogue elevations and single occupancy. Queuing or different hardware could change it.

| Installation | Powered wheels | Return parts | Return bounds in metres, width × depth × height |
| --- | ---: | ---: | --- |
| [Reference](../shared-physics/PROTOCOL.md) | 58 | 138 | 3.061 × 7.003 × 1.193 |
| [Prototype](../compact-room/protocol.md) | 19 | 54 | 1.710 × 4.164 × 1.297 |
| Shared returns | 8 | 22 | 0.575 × 3.704 × 1.037 |

Bounds span the return contact surfaces at rest. They exclude the core, supports and housing clearances. Stock qualification remains open. Measure the custom Y guides and collars, wheel rise and drive capacity, mounts, barrel discharge and X's magnetic separation across arrival speeds and offsets. The model mixes a 40 mm core pitch with 60 mm wheel pitch.

## What survived repeated drops

The [protocol](protocol.md) fixes a fresh world per trial. Within each word the same B stays in play. The [observer](../shared-physics/room.mjs) checks the paths, exit, inverted D, both phase levers at 1, settled mechanisms and B back in the tray. Each count below covers complete words.

| Fixture | Development grid, LLSS | Held-out runs | Stress runs |
| --- | ---: | ---: | ---: |
| Eight wheels, 5 g | 18/18 | 16/18 | 3/4 |
| Eight wheels, 5.4 g | Failed a neighboring placement | 18/18 | 2/4 |
| Nine wheels, 5 g | 17/18 | 17/18 | 4/4 |

The 5 g eight-wheel grid crossed feed offsets −12, −10 and −8 mm with neck heights 65, 66 and 67 mm at 124 mm collector spacing, from both poses. At its center, successful held-out requests took 65.34–68.04 simulated seconds for Blind and 1.30–1.33 for Branch. Both starts completed 16 alternating requests. Removing each of the 22 return parts separately broke Blind from both starts, with 37 escapes and seven incomplete routes.

Three failures from D = 0 are especially useful. The [232 raw trials](physics.jsonl.gz) use zero-based indices and 960 ticks per second.

- **146 and 150** share the prefix `SSLL`. On request four B crosses X.control at tick 69621, followed by C at 69701. C exits and B returns, yet D stays at 1. Neither marble reached D.
- **162** fails on Blind seven. B takes X.control and C takes X.helper. C flips D and leaves through S1.control. Both phase levers remain at 0.
- **210** uses nine wheels. On request seven of `SLSLSSLL`, both marbles reach merge3 again. Only C crosses the barrel outlet a second time. H remains at 0.

## Reproduce

From this directory with repository dependencies installed, Node 24 and Lean 4.24.0 on PATH, run

```sh
node test-plan.mjs
node test-contract.mjs
node audit.mjs
node verify.mjs
node verify.mjs --replay 64 65 146 162 210
```

[Verification](verify.mjs) compares recorded successes with the leaf interpreter per marble and checks failure coverage. The replay flag reruns the [physics trials](pilot.mjs). Omit the indices to repeat all 232. Records 64 and 65 are the two successful center runs. The initial `h` loads B once. See the isolated [Y tests](confluence-test.mjs), [Y records](confluence.jsonl), [phase bank tests](relay.md) and [phase records](relay.jsonl) for checks before the barrel.
