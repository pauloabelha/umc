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

## Gate 1 — verified MarbleCore and CPU (open)

Owner priority refinement, 24 December 2026, 20:51 and 21:13 Rio:
complete Gate 1A before addressing Gate 1B. Keep the original Gate 1
exit criteria and never substitute a fast host operation for a circuit.

### Gate 1A — Marbly-8 complete vertical slice (passed)

* Use the existing verified Reg and word ALU contracts; finish only the
  minimal actual comparison/branch flags (Z, C/N) and one-bit shift
  needed for a small instruction set.
* Wire a real fetch–decode–execute controller over shared retained
  registers and bounded serial RAM. Target four 8-bit registers and
  16×8-bit words. PC, instruction selection, conditional branches,
  arithmetic and memory accesses must be actual shared-switch
  traversals, not host dispatch or a copied shadow store.
* Prove uniform single-instruction Honesty **and Progress** for all 16 supported opcodes and every legal locally-ready starting state of the actual fixed CPU, with exact ROM, initialized caller markers and complete retained frame. Distinguish capacity/fault from genuine HALT, and prove the first architectural checkpoint. Per-receipt soundness is not sufficient. Compose the uniform theorem directly with the Gate 0 native adapter for all admitted schedules and exact contact/debt accounting; do not re-prove scheduling per opcode.
* Compile/assemble and execute Fibonacci (then sorting if useful) in
  UMC-Fast. Randomized UMC-Zoom checks must replay literal VTech-Net
  events with matching retained state/debt. Report any physically
  unqualified lower assumption separately.

Do not touch Gate 1B or Gates 2–6 until Gate 1A closes. The sole work objective is the remaining uniform instruction/body/caller-return proof and final clean audit. Do not wait for a globally optimized TreeRAM or generalized parallel bus before completing that small vertical slice. An explicitly proved bounded
baseline is preferable to a speculative fast design.

### Gate 1B — Marbly-32 and TreeRAM scale-up (locked pending owner direction)

Scale the real word hardware and controller to 32-bit, 16/32 registers,
TreeRAM(20,32) (4 MiB) and the Observer Curtain MMIO boundary.
Generalize the shared bus and improve memory/addressing cost only after
1A. Prove actual logarithmic-depth routing and measure memory footprint,
address setup, transport/calls/debt separately. Do not assert O(k+w) if
the real implementation does not establish it. Maintain explicit
Blueprint/Spec, complete state/cost and native-schedule correspondence.

**Gate 1 exit:** verified Marbly-32 assembly execution with exact modeled
room/contact telemetry and automated UMC-Zoom fuzzing against the actual
VTech-Net. Full pinned clean Lean build and audit; zero sorry or custom
axioms. Only then unlock Gate 2.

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

## Gate 1A acceptance, 24 December 2026 at 21:51 Rio

See [final evidence](GATE1A-EVIDENCE.md), [proof index](GATE1A-PROOF-INDEX.md), and [checklist](CHECKLIST.md). The all-16 uniform instruction theorem, conditional native schedule refinement, freshly regenerated named program and randomized Zoom checks passed. The clean-output build was resumed after an isolated process exit 137 in ResourceComparison; 333 jobs, 7,417 declarations, 144 dependency checks, 440 locked files, zero sorry and standard axioms only. Do not start Gate 1B without fresh owner direction.
