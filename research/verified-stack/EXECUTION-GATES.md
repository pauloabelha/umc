# Verified UMC stack: execution gates

Owner's execution specification, 24 December 2026. The [Constitution](../../CONSTITUTION.md)
and the [proof registry](README.md) are the source of constraints and evidence.
This is a sequential engineering programme, not a list of accomplishments.

## Non-negotiable rules

* Every accelerated operation has an explicit elaboratable UMC-IR blueprint
  that mechanically lowers to conditional VTech-Net one-barrel rooms.
  A replay matches the actual retained state, active port, and pending helpers.
* UMC-IR is the narrow waist. Each core above it is deterministic; asynchronous
  helper interleavings below it are modeled, not erased.
* A closed gate requires a clean pinned Lean `lake build`, no `sorry` or
  unjustified axioms, an axiom audit of the actual statements, and reproducible
  execution evidence at the relevant public entry point.
* Each MarbleCore block exports both Blueprint and Spec, with a verified
  state refinement and exact contact cost (including any potential term).
* Transport, energy, storage, overflow, failure and halting remain distinct.
  Random tests do not prove schedule independence. Geometry design-rule
  checks do not prove physics. Conditional VTech-Net is not evidence of
  stock VTech mechanical qualification.

## Gate 0 — the narrow waist (conditional gate passed; see GATE0-EVIDENCE.md)

0.1. Elaborate typed hierarchical ports and wires with distinct instance IDs
and validated connections. Prove that independent hierarchical traversal
expansion and flattened execution have exactly the same chronological events.
Reject malformed wire, port, scope, state and endpoint certificates.

0.2. Map the ideal shared-switch sites and destinations to native one-barrel
rooms in `OneBarrelNetwork.lean`. Preserve `R(b,r)` at every boundary and
account for contact potential `n + d_end = c + d_start`. Prove every
admissible completed asynchronous execution refines its accepted ideal
receipt; progress and any scheduling fairness assumptions must be explicit.
No reset of pending helper state between calls.

0.3. Use the existing compiled 165,760-site Tic-Tac-Toe CPU. At a real
instruction checkpoint, expose actual UMC-IR traversal and replay through
the independent VTech-Net event machine under varied helper schedules.
Check all projected retained bits, outlet/control identity and residual
helper validity, not merely game output. The live UI must pause and replay
without altering the running state. Include a broken-route negative control.

**Exit:** integrated zero-sorry theorem connecting hierarchical receipts and
native asynchronous room executions, plus live actual game Zoom. Stock
mechanical tests remain separate; no fabricated VTech assembly.

## Gate 1 — verified MarbleCore and CPU (next eligible)

Define Reg(w), RippleALU(w) (arithmetic, logic, shifts, flags) and TreeRAM(k,w)
as parameterized dual-face blocks. Prove ready-bank restoration, exact
blueprint/spec correspondence and contact cost. Establish the proposed
O(k+w) TreeRAM access bound, rather than assuming it from tree shape.
Build Marbly-8 with four registers and 16 eight-bit words; run Fibonacci and
sorting with Zoom comparison. Then Marbly-32, 16/32 registers and TreeRAM(20,32)
(4 MiB) plus explicit MMIO boundary. Exit: verified 32-bit assembly execution,
exact modeled resource telemetry, randomized Zoom regressions.

## Gate 2 — real MarbleC frontend (locked)

Retarget an established minimal C frontend or LLVM backend, documenting the
supported C semantics/undefined behavior boundary. Compile sorting, SHA-256
or CRC32, Game of Life, and a software raycaster. Emit a manifest and verify
the actual compiled artifact through UMC-Check. Exit: compiled C workloads,
checked manifest, execution and Zoom checks, no hidden host-side workload.

## Gate 3 — UMC-View v2 (locked)

Deterministic H-tree/functional region floorplan, projected 2D lattice and
optional 3D tiers. Stream real deltas/counters for fast heatmap and bitplane,
individual ideal switch events at slow speed and native room microsteps
in microscope mode. Distinguish layout from physically qualified geometry.
At any supported pause, identify the corresponding source span, instruction,
scope, switch, and modeled VTech location or explicitly say unavailable.
Switch engines at checked checkpoints, or replay from them. Exit: measured
60 FPS target on stated hardware, smooth actual Zoom on C workloads, no
inferred traffic presented as observed events.

## Gate 4 — neural inference (locked)

Implement integer GEMV, activation, softmax and normalization with a specified
precision/rounding/overflow scheme, checked bit-exactly against an independent
reference. Run a small 15K–100K parameter transformer, then pinned GPT-2 Small
(124M parameters, int8). The 128 MiB nominal TreeRAM(25,32) address space is
a starting capacity, not a proof that weights, activations and KV cache fit:
state the actual memory requirement and distinguish packed vs unpacked words.
Do not use host tensor computation as UMC execution. Exit: authentic token
generation for both models, exact modeled resources and live trace checks.

## Gate 5 — parallelism (locked)

Model SyncBarrel(P), PingPongRAM, barriers and explicit ownership transfers.
Prove BSP determinism, safety and progress of admissible schedules rather
than assuming atomic swaps or absence of physical races. Shard inference
kernels across independent control marbles. Exit: checked BSP theorem and
visible multi-marble inference, honest contact and wall-clock comparisons.

## Gate 6 — publication and artifact (locked)

Produce anonymized version-pinned proof bundle and one-command build/audit,
reproducible workloads, exact resource and speedup measurements, runnable
viewer with Zoom, disclosure of AI assistance, and data availability.
Target the venue appropriate to demonstrated contribution, not prestige
alone. No submission is implied by this plan.

The existing FUN paper, FUN Student, engineering booklet and independent
abstract research papers remain separate, versioned and indexed.
