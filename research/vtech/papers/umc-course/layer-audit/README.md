# All eleven student circuits: adjacent compiler and route replay audit

This is an additive audit of the exact staged student-course engine, not
a new machine, updated PDF or gate closure. The source manifest locks the
actual engine, lesson inputs, source evaluator and prior native checker.

## Results, 26 December 2026

| Lesson | Declared inputs | Native schedule replays |
|---|---:|---:|
| Bit | 2 | 10 |
| Loop | 4 | 20 |
| NOT | 2 | 10 |
| AND | 4 | 20 |
| OR | 4 | 20 |
| NAND | 4 | 20 |
| IF | 2 | 10 |
| Two-bit adder | 16 | 80 |
| Jump | 2 | 10 |
| INC | 16 | 80 |
| DECJZ | 16 | 80 |
| **Total** | **72** | **360** |

All executions match their expected result, and all 360 native schedule
replays match the full retained stores at 2,025 architectural checkpoints.
There are 55,814 ideal crossings over the unique input cases, or 279,070
crossings across the five schedules. The independently reconstructed native
contacts total 1,909,051; remaining helper debt 44,439; charged contacts
1,953,490. Local contact-associated route segments = 3,093,369;
local entry chain records = 837,210; inter-room route records (including
one launcher chain per run) = 422,760. These are logical segment records,
not physical parts, continuous trajectories, true elapsed time or energy.
The same shared path can represent both material classes when they are
released together; counts are not inflated into independent ball tracks.

## What is independently checked at each boundary?

- L5 → L4: 70 MarbleC source cases evaluate to the same final allocated
  state as the independent Marbly interpreter. The source evaluator shares
  the existing parser; it does not execute emitted assembly. Two Jump
  cases begin in Marbly because MarbleC's subset has no goto. This is
  **final-state** agreement, not source-level stepping equivalence.
- L4 → L3/L2: assemble the actual image; compare the full ROM and data
  image and every Marbly checkpoint with a literal ideal-switch
  traversal, including every retained copy and ready-frame marker.
- L2 → L1: execute the native network under five explicit schedules.
  A separate streaming checker reconstructs contact identity, local
  device rules, pending helper state, first exit and contact/debt
  balance. The actual completed ideal and native crossings agree.
- L1 route representation: the earlier local contact checker now also
  checks the true entry chain from S or L. The new global checker
  independently reconstructs all directed original and merge output
  routes, checks the actual launch entry, two distinct merge inlet
  sockets, unique source ownership, all final wire destinations, and
  absence of unreachable routes or cycles. All four distinct layouts
  are checked, including wires not used by the input suite. Live
  observations must match the independent route chain.
- L0: deliberately **OPEN**. The layout is an integer-coordinate
  conditional transport graph. No stock components, physical lift
  stacks, supports, port capture, clearance or dynamics thereby proved.

## Negative controls

Nine adversarial changes are rejected. In particular, one swaps targets
of two links while retaining all local merge inlet counts, creating a
genuine directed merge cycle. Another swaps two unique final destinations
without changing endpoint occupancy. Both satisfy local counts; both
fail the global graph obligation. Seven further controls cover duplicated
source ownership, incorrect source and destination socket, continuation
to a nonmerge source, duplicate merge inlet, broken local S-entry, and a
truncated route report at an actual crossing.

## Reproduce

From this directory, with Node 24.24.0:

    sha256sum -c source.sha256
    node test-course.mjs
    sha256sum -c SHA256SUMS

This is a tested independent JavaScript checker, not a Lean theorem about
it, a general compiler proof or a qualified physical assembly. Keep the
course snapshots and earlier Lean proofs separate. The next important
check is source-level checkpoint correspondence using compiler origin
labels and independent control-flow traces, especially loop iterations.
