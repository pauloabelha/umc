# Gate 0 evidence — narrow waist

24 December 2026. This gate concerns the **conditional discrete models** L2
and L1. It does not qualify stock Marble Rush geometry, physical timing,
external input/launch mechanisms, or an entire verified C compiler.

## Formal chain

1. [TypedElaboration](../../prior-art/TypedElaboration.lean): binary recursive
   typed ports, structural wrapper, distinct contiguous leaf identities;
   `flatten_event` proves that the independent hierarchical destination
   resolver and elaborated flat table produce the identical event.
   `flatten_sound` lifts this to arbitrary finite chronological receipts.
2. [FlatImport](../../prior-art/FlatImport.lean): balanced composition exposes
   all actual leaves and binds the literal input graph with a structural
   root wrapper. No padding switch or state is introduced.
   `importCircuit_exact` gives exact flattening for each accepted nonempty
   finite fixed-S/L network, preserving every outlet and state index.
   [FlatImportFixture](../../prior-art/FlatImportFixture.lean) checks a
   generated 136-site CPU (408 wires) by kernel reduction.
3. [OneBarrelReceiptAdapter](../../prior-art/OneBarrelReceiptAdapter.lean):
   `blueprint_metered` instantiates the actual typed hierarchy, the literal
   native one-barrel pass and first exit for every native Delay stream.
   All real room bits match, even from a boundary with nonzero return debt.
   `Metered`, `metered_balance`, `actual_budget`, and `sum_balance` establish
   cumulative modeled local contacts plus end debt = sum of the required
   contact budgets plus start debt. Required budgets are 2 per S and 12
   per T/L **modeled local events**, not total collisions or lift cycles.
4. [OneBarrelBoundaryAdapter](../../prior-art/OneBarrelBoundaryAdapter.lean):
   `next_blueprint_metered` proves that an accepted positive trace reaches
   the first next declared checkpoint, even when it is an internal inlet.
   A current checkpoint can itself be in the set; intermediate positive
   prefixes cannot. This avoids falsely treating shared ALU instruction
   scopes as physically disjoint subcircuits.
5. Regressions in the corresponding Examples modules reject broken carry,
   malformed ports, missing wires, skipped events, invalid residual state,
   and continuation beyond first checkpoint. The arbitrary local priority
   streams are work-conserving in the existing abstract asynchronous model;
   no general continuous-time or unfair physical scheduler theorem.

## Actual compiled game

The generator remains the existing fixed ROM/data S/L CPU, not the game
oracle. The full game table is 165,760 sites / 497,280 destinations, 128
instruction entries; the independent balanced importer comparison matched
all 497,280 wire destinations and all 331,520 leaf inlet identities.
Wire vector SHA256 (int32, little endian):
`994099182f7fc017caf75b7b506115105b2be12106cde04b3538fc79a7ea343f`.
See [import checker](../../prior-art/gate0-import-check.mjs) and
[recorded results](../../prior-art/gate0-import-check.log).

The VTech branch exact tested snapshot
[014391ce](https://github.com/pauloabelha/umc/tree/014391cefcf0c93db9581466ad5cf7d2f9ac229e)
contains the independent discrete runtime
[OneBarrelNet](https://github.com/pauloabelha/umc/blob/014391cefcf0c93db9581466ad5cf7d2f9ac229e/research/vtech/lab/one-barrel-net.mjs)
and [Zoom evidence](https://github.com/pauloabelha/umc/blob/014391cefcf0c93db9581466ad5cf7d2f9ac229e/research/vtech/lab/GATE0-ZOOM.md).
The native Lean local transition table was exported and compared against the
JS transcription: 1,956 rows agree; 196,608 local priority words tested.

24 moves, 387,408 true switch crossings, 630 full-array ISA boundaries,
and 38 actual instruction checkpoint replays under each of five policies
passed. Browser passes at 320, 390 and 1440 pixels included pause, replay,
completion, subsequent move and reset, with the live state unchanged by
the debugger. The first paused instruction has 168 actual switch crossings;
contacts differ per policy because end debt differs. The complete first X
move required 12,988 ideal calls and 90,916 modeled contacts. The following
O move left two contacts owed: cumulative 28,364 ideal calls,
198,546 executed + 2 owed = 198,548 required.

[Live preview](https://umc-nhdnmfv3t-pauloabelhas-projects.vercel.app/).

The concrete full-scale fixture is external data validated by an executable
checker, not a gigantic kernel-reduction term; the universal accepted-input
theorems are kernel-checked. The browser's execution correspondence is
tested, not a formally verified JS compiler. Real mechanical part
qualification and transport/layout accounting remain independent obligations.

The external proof interface is now also connected directly:
[FullImportCheck](../../prior-art/FullImportCheck.lean)
`replayCheck_sound` derives the exact typed hierarchy and its first-positive
checkpoint trace from the admitted data; `replayCheck_native` derives the
native one-barrel execution for every admitted schedule and arbitrary
matching initial helper stages, including its full-state/cost contract.
The actual first PC0→PC1 receipt (cursor 2547→5099) has 168 specific S/L
crossings and all 165,760 retained bits at both boundaries. The Lean CLI
accepted it; mutations of an old bit, a final retained bit, and a deleted
event were rejected. The independently exported ROM SHA256 is
`7a8c8ff33eb7aa49c1839e2feedf7cce99a3ba9413ed8b6ff2fbd953be2ab5ef`.
Reproduce with [the typed importer instructions](../../prior-art/GATE0-TYPED-IMPORT.md).

The balanced imported ownership hierarchy preserves flat identity and ports,
but it does not reconstruct logical ALU or source-program grouping.
Blueprints for those reusable blocks remain Gate 1 work.

An independent audit rechecked the actual browser generator against the
exported board: all 128 PC entries are distinct and match the same table
(entry-vector SHA256 int32le
`6e35eb3205fb6e030e2132c8d4a0104d82dc3e978e5794eba05498b6084a6d53`).
The square-0 and square-4 input receipts have the same 168 events and
next PC, but distinct retained input bits, as expected. Their exact
data states are checked separately in [replay-gate0.sh](../../prior-art/replay-gate0.sh).

[FullImportInitialization](../../prior-art/FullImportInitialization.lean)
removes the separate matching-state hypothesis for a genuine fresh start:
`replayCheck_native_from_rest` proves all-schedule completion and exact
cost with zero starting helper debt. Later checkpoints use
`replayCheck_native` and the retained actual helper stages, never this
fresh initializer.

[Full reproducible replay output](../../prior-art/gate0-replay.log) includes
both square-0 and actual live square-4 inputs and explicit checker
rejections of all three corruptions. The external initial and final
arrays, not just the decoded gameboard, agree.

## Gate result

**Gate 0 passes at the conditional UMC-IR → VTech-Net boundary.** The
clean integrated Lake build passed 178 jobs before the final initialization
lemma, and the final integrated build/audit passed 179 jobs, 215 locked
files, 3,578 theorem declarations, and 80 native dependency checks.
See [integrity receipt](../../prior-art/gate0-integrity.txt).

This satisfies the specified theorem plus live Zoom gate. It neither
proves the full source compiler nor establishes physical universality of
unmodified VTech stock. Gate 1 is now eligible within the abstract
verified substrate. Physical claims still require real placement, transport
and mechanical qualification.
