# UMC repository map — 26 December 2026

This index separates the universality and boundary-theory papers, the
student course, the verified stack and the mechanical qualification program.
The pinned historical links remain valid regardless of subsequent integration.
The Constitution governs all changes; no mathematical result is a physical
stock-kit guarantee.

## Published source locations (exact verified snapshots)

- [Boundary Spectrum](https://github.com/pauloabelha/umc/blob/2f4d19b9d8f7de0ae236949ccd9462225a02a00f/prior-art/boundary-spectrum/SPECTRUM.tex)
- [When May a Marble Stop? label-cut edition](https://github.com/pauloabelha/umc/blob/2f4d19b9d8f7de0ae236949ccd9462225a02a00f/prior-art/fun-label-cut-edition/FUN.tex)
- [Label-cut student edition](https://github.com/pauloabelha/umc/blob/2f4d19b9d8f7de0ae236949ccd9462225a02a00f/prior-art/student-label-cut-edition/STUDENT.tex)
- [FUN: Marble Rush universality](https://github.com/pauloabelha/umc/blob/c751a9b34fa535dce3db650bf7333e9c00191484/prior-art/marble-rush-fun-edition/FUN.tex)
- [FUN student study edition](https://github.com/pauloabelha/umc/blob/c751a9b34fa535dce3db650bf7333e9c00191484/prior-art/marble-rush-student-study-edition/STUDENT.tex)
- [Verified stack execution gates](https://github.com/pauloabelha/umc/blob/c751a9b34fa535dce3db650bf7333e9c00191484/research/verified-stack/EXECUTION-GATES.md)
- [Gate 1A proof index](https://github.com/pauloabelha/umc/blob/c751a9b34fa535dce3db650bf7333e9c00191484/research/verified-stack/GATE1A-PROOF-INDEX.md)
- [Gate 0 evidence](https://github.com/pauloabelha/umc/blob/c751a9b34fa535dce3db650bf7333e9c00191484/research/verified-stack/GATE0-EVIDENCE.md)
- [Typed elaboration](https://github.com/pauloabelha/umc/blob/c751a9b34fa535dce3db650bf7333e9c00191484/prior-art/TypedElaboration.lean)
- [Flat import](https://github.com/pauloabelha/umc/blob/c751a9b34fa535dce3db650bf7333e9c00191484/prior-art/FlatImport.lean)
- [Native refinement adapter](https://github.com/pauloabelha/umc/blob/c751a9b34fa535dce3db650bf7333e9c00191484/prior-art/OneBarrelReceiptAdapter.lean)
- [Full import initialization](https://github.com/pauloabelha/umc/blob/c751a9b34fa535dce3db650bf7333e9c00191484/prior-art/FullImportInitialization.lean)
- [Uniform Marbly-8](https://github.com/pauloabelha/umc/blob/c751a9b34fa535dce3db650bf7333e9c00191484/prior-art/Marbly8Uniform.lean)
- [One-barrel physical-model proof](https://github.com/pauloabelha/umc/blob/2f4d19b9d8f7de0ae236949ccd9462225a02a00f/research/shared-toggle/universality/OneBarrelNetwork.lean)
- [Original universality manuscript](https://github.com/pauloabelha/umc/blob/2f4d19b9d8f7de0ae236949ccd9462225a02a00f/research/shared-toggle/universality/UMC-Universality.tex)
- [VTech laboratory](https://github.com/pauloabelha/umc/blob/4fac0cf3b1f9212f0f02c173bac342e6f7508ca2/research/vtech/lab/README.md)
- [Counter fixture](https://github.com/pauloabelha/umc/blob/4fac0cf3b1f9212f0f02c173bac342e6f7508ca2/research/vtech/lab/counter-fixture.mjs)
- [Counter tests](https://github.com/pauloabelha/umc/blob/4fac0cf3b1f9212f0f02c173bac342e6f7508ca2/research/vtech/lab/test-counter.mjs)
- [Stock qualification](https://github.com/pauloabelha/umc/blob/4fac0cf3b1f9212f0f02c173bac342e6f7508ca2/research/vtech/lab/STOCK-QUALIFICATION.md)
- [Static fit](https://github.com/pauloabelha/umc/blob/4fac0cf3b1f9212f0f02c173bac342e6f7508ca2/research/vtech/lab/L0-STATIC-FIT.md)
- [Marbly-8 runtime](https://github.com/pauloabelha/umc/blob/4fac0cf3b1f9212f0f02c173bac342e6f7508ca2/research/vtech/lab/marbly8.mjs)
- [Marbly-8 tests](https://github.com/pauloabelha/umc/blob/4fac0cf3b1f9212f0f02c173bac342e6f7508ca2/research/vtech/lab/test-marbly8.mjs)

## Course and adjacent-layer vertical slices

- `research/vtech/papers/umc-course/README.md`: Universal Marble Computer,
  Progression Edition (51 pages, 26 December), the canonical student-book candidate.
  The 43-page edition is retained under `editions/2026-12-25/`.
  The new `primitives/` directory contains independent two-switch counter, INC,
  DEC and DECJZ traces and tests; no stock physical qualification is implied.
- `research/vtech/lab/vertical-slices/`: three adjacent compiler adapters,
  four independent execution engines, source examples, and regression tests.
- `research/vtech/papers/umc-course/receipt-extension/`: independent native
  receipt replay and Lean component-index algebra. These two checks do not
  constitute a kernel proof of the JavaScript checker.
- `research/vtech/papers/umc-series/`, `umc-student/` and
  `stack-student/vol-01/`: preserve as previous editions or separate material.
  Do not list all editions as current.
- Course `engine/` is a pinned reproducibility snapshot, not a second
  production implementation. Retain it in the portable release archive;
  after integration the live book build should import the canonical runtime
  from the adjacent lab, with a reproducibility hash check. Do not silently
  switch from the archived implementation.
- `BitFlipData.olean` is generated; exclude it from a future source commit
  after retaining the exact staging receipt. Generate it with Lean.

## Historical snapshot reconciliation

| Snapshot | Tracked blobs | Lean sources | Relative to pre-integration main |
|---|---:|---:|---|
| pre-integration main | 1509 | 226 | baseline, 2f4d19b |
| VTech | 1935 | 233 | +426, 2 changed, no missing main paths |
| research/directed-gizmos | 2047 | 456 | +601, 28 changed, 63 main paths absent |

The 63 absent paths include the Boundary Spectrum modules and paper,
Changing Boundaries, short-call artifacts and protection experiments.
The preservation-first integration candidate keeps the existing 63 paths and
reconciles shared build/import manifests explicitly. The current main label-cut
and student manuscript editions are preserved as complete source/PDF/manifest
sets rather than overwritten with the older proof-branch versions. These are snapshot path comparisons,
not a three-way merge simulation. The VTech changed paths are index.html
and vite.config.js.

## Definition of a clean repository

1. One root research index, with titles distinct by contribution; map each
   theorem family to source, build target, proof scope and student explanation.
2. Canonical runtime and compiler modules, each depending solely on the
   adjacent layer; recursive ownership distinct from cyclic wiring.
3. One circuit source and one test file per lesson. For each, record input
   domain, layer boundary, actual traversal, failure test and exact scope.
4. Distinguish L1 conditional logical model from L0 source-derived simulated
   geometry and measured stock hardware. No renderer may invent routes.
5. Run npm test, npm run build, clean lake build and axiom audit; run all
   adjacent compilers and negative controls, regenerate book figures and
   receipts from the matched source; preserve failed physical tests.
6. Only then update main with a nonforce integration commit and confirm it
   remotely. No overnight push.

Scope: the current 4-opcode course ISA is not the 16-opcode Gate 1A CPU.
The stack manuscript remains a separate deliverable; do not relabel the
engineering booklet as a completed PLDI paper. The generic abstract
physical-computation research remains distinct from the Marble Rush FUN paper.



## Audited integration candidate (historical receipt)

[Integration evidence](../research/verified-stack/evidence/integration-2026-12-26/README.md)
records a fresh combined build followed by an isolated identical-source retry
of ResourceComparison: 345 jobs, 8,019 PriorArt/MarbleCore theorem declarations,
202 dependency checks and 452 locked files, zero sorry and standard axioms only.
The 143 existing runtime tests, 14 compiler/slice tests, production build,
four GPU schema tests and exact named-program artifact replays pass.
The runtime candidate and combined proof build consumed matching pinned
source blobs. The integration snapshot had 155 standalone mechanical lemmas. The
[current mechanical index](../research/vtech/mechanics-contracts/proof-index.json)
now independently audits 194 named theorems across 22 modules; the
[connected receiver seam](../research/vtech/mechanics-contracts/receiver-seam/README.md)
records 20 nominal traversals and the earlier separation-corridor result.

No new Gate 1B or later milestone is implied. Physical stock qualification,
tolerances, actual handoffs and field reliability remain open.

The [threshold rendezvous screen](../research/vtech/mechanics-contracts/barrel-threshold/README.md)
checks when an additive quasistatic load threshold implements the same
abstract barrier for k admitted participants. This is conditional; actual
stock threshold, distinct admission, discharge, return, and liveness are open.

The [distinct-seat torque screen](../research/vtech/mechanics-contracts/barrel-threshold/seat-torque/README.md)
refines the threshold premise when positions affect moment. Same count may
produce different release outcomes. Exact two-seat interval iff and swap
identity are checked; general assignment argument tested; stock seats and
actual dynamics are not qualified.

The [receiver rolling-momentum ledger](../research/vtech/mechanics-contracts/receiver-seam/rolling-budget/README.md)
proves conditional point-impulse cancellation and bounds off-axis effects.
Whole-run holdout failures are retained; neither stock qualification nor
a prospective uniform error law follows.

## Main integration and proof hardening — 26 December

Main was fast-forwarded, without discarding either history, from 2f4d19b
to e63633e. All 1,509 paths of the previous main and all 2,047 of the
Gate 1A snapshot remain present. The [statement review](../research/verified-stack/evidence/main-integration-2026-12-26/REVIEW.md)
separates kernel checking from semantic non-vacuity. New named witnesses
cover source-domain admission, actual native write and divergence,
failed wire/terminal examples, and independent CPU boundary decoding.
The 194 standalone mechanical theorems remain conditional, including the
explicit failed receiver envelopes; no gate or stock claim has changed.

The [event-time monitor](../research/vtech/mechanics-contracts/event-time/README.md)
adds exact robust/possible interval-order tests and a complete linear-time
finite-chain feasibility check. Existing sampled event histories retain
unresolved order and readiness; no new physics or hardware is claimed.

The [local room single-seam result](../research/vtech/layout-proof/evidence/local-room-single-seam-2026-12-26/README.md) proves exactly two possible single powered links in the 20-edge local height-only relaxation, each with a sharp eight-level gain. No stock routing or dynamics follows; prioritize pre-barrel if actual parts support it.

The [local seam traffic audit](../research/vtech/layout-proof/evidence/local-room-seam-traffic-2026-12-26/README.md) checks 560 terminal paths and proves token-flow conservation. Paired release must count two marbles even though one edge is highlighted. The before- and after-barrel seams have identical settled token workload; physical capacity and stock fit are open.

The [M-61 pre-barrel candidate](../research/vtech/layout-proof/evidence/m61-pre-barrel-candidate-2026-12-26/README.md) binds the manufacturer's documented two-sided bucket lift to the final merge and powered link 8. Exhaustive logical feed-word projection shows mixed roles on the left feed in 495 of 560 paths, invalidating a dedicated-material-per-feed assumption. Candidate only: stock fit, measured arrival/readiness, M-18 connection and physical validation remain open.

The [bidirectional minimality screen](../research/vtech/layout-proof/evidence/bidirectional-minimality-2026-12-26/README.md)
constructs a two-switch modulo-four INC/DEC component with one shared exit,
using the identity x−1 = x+2+1 (mod 4). Two local Lean theorems and 3264
independent model runs check the literal fixed graph, including a broken carry.
A separate exhaustive finite search over up to three ideal switches (including
arbitrary reachable boundary encodings and feedback) finds no implementation
with distinguishable positive and negative wrap outputs. The known four-switch
paired register supplies that stronger interface. This lower-bound search is
not yet a kernel proof; no stock assembly, capacity-safe DECJZ, or new physical
qualification is implied.

The [one-wrap-flag experiment](../research/vtech/layout-proof/evidence/one-wrap-flag-2026-12-26/README.md)
fills the middle rung: three ideal switches implement modular INC/DEC
with an old-zero underflow report. The literal construction has three
kernel-checked Lean theorems and 12,240 native/ideal replays. Exhaustive
fixed-wire search excludes one- and two-switch witnesses for that interface.
It separately excludes true guarded DECJZ on up to three switches; the
four-switch two-report modular upper bound is not a guarded DECJZ upper
bound. All lower bounds are computational, not yet Lean-certified;
the physical qualifications are unchanged.

The [guarded DECJZ experiment](../research/vtech/layout-proof/evidence/guarded-decjz-2026-12-26/README.md)
now supplies the missing upper bound: four fixed shared switches,
two ordinary data poses and two restored temporary poses, implement modular
INC and true guarded DECJZ (zero unchanged, distinct Zero exit). All eight
contracts kernel checked, 12,240 independent native/ideal schedule replays,
including explicit missing-branch negative control. Combined with the earlier
exhaustive search, the minimum is four in this finite ideal model (lower
bound computational). No positive-overflow report, unbounded capacity or
stock qualification follows.

The [M-56 lower-track stall audit](../research/vtech/mechanics-contracts/m56-lower-stall/README.md)
replays eight frozen ordinary-marble inputs at three solver timesteps.
Both 960 Hz stalls are supported by the same three segmented T-17 wall
colliders; both disappear at 480 and 1920 Hz. This is numerical sensitivity,
not a reliability improvement or a stock geometry certificate. The exact
observations and reproducer are archived; no upper-layer proof changes.

The [M-56 factory observation fixture](../research/vtech/mechanics-contracts/m56-factory-fixture/README.md)
transcribes the manufacturer A3/D3 assembly through step 3-4, with the
T-04 and T-06 observation paths before possible reconvergence at F3.
The F7/I7 T-17 arrangement is explicitly distinct. Source topology only;
no dynamics or stock sorting qualification follows.

The [T-04 projected factory-arc inlet screen](../research/vtech/mechanics-contracts/m56-factory-arc/README.md) derives perpendicular planar port directions from the A3/C1 plan. Of 216 descending-track cases, chord-aligned launches pass 216 while plan-tangent launches pass 210. A matched 24-case intervention locates the six discrepancies at the inlet, not the outlet observer. Eight-section candidates pass all 108 descending cases under the tested settings; zero-drop and missing-segment failures are retained. Projection only, height/profile/stock fit and readiness unqualified.

The [M-56 factory tier audit](../research/vtech/mechanics-contracts/m56-factory-tiers/README.md) identifies the separate parallel-plan A3 and A5 stacked B-01 instances with perpendicular rail axes across steps 3-2–3-4. The upper M-56 mount and lower T-04 inlet are distinct. A unique-instance, pre-F3 adjacency cut cannot connect them by visible rails alone; all three fictitious support-join controls and the flattened projection create a spurious connection. Source geometry only; actual ordinary-release path, B3/C3 roles, port heights and stock fit remain open.

The [M-56 first free-fall envelope](../research/vtech/mechanics-contracts/m56-factory-drop/README.md) identifies the manufacturer's explicit ordinary-marble drop in the construction overview (571600 PDF p.3). Removing the inferred T-17 receiver prior to launch gives 81 contact-free ordinary runs, 324 fixed-height crossings and agreement with ballistic transport within 0.002407 cells across three rates. Exact sampled receiver footprints are archived. Neither the real B-02/B-01 catch nor the upstream release is known; no stock sorting certificate follows.
