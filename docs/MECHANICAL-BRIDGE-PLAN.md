# UMC mechanical bridge: master plan (26 December 2026)

Status: research plan, not established certification. Constitution governs; no
overnight remote changes. Keep existing Gate 0 and Gate 1A mathematical scope.
Do not unlock Gate 1B, Gates 2–6 or alter existing proofs to accommodate failures.
See RESEARCH-INDEX.md for pinned branch sources and integration checklist.

## Stack
L5 MarbleC source operational semantics; adjacent compiler correctness.
L4 Marbly ISA; instruction simulation over hardware and exact control.
L3 MarbleCore parameterized specifications, blueprints, source frame, costs.
L2 UMC-IR typed hierarchical and flat switch graphs, exact trace elaboration.
L1 VTech-Net asynchronous mechanical event automata, native traces and debt.
L0.5 VTech-Mechanics: hybrid component dynamics and certified boundary contracts.
L0 VTech-Geom: known parts, mating, supports, clearance, gravity, powered lifts,
physical parameter identification and independent hardware tests.
UMC-View projects the same artifacts and state; no independent routes or updates.
The new proof interface is not a fourth compiler or another simulator.

## Contract definition and acceptance
For every inlet i, retained logical bit (or state) b, parameter p in a nonempty
tolerance set, and incoming physical state x in A_C(i,b,p):
- A describes position, velocity, spin, geometry, mechanism pose, readiness,
  timings, and assumptions on other tokens and external interactions.
- H_C must be constructed from stated, validated hybrid flow, guard, reset and
  impact/friction model. Existence, nonuniqueness and Zeno/jam handling explicit.
- All maximal admissible executions reach the intended first public exit in
  bounded time, without loss or spurious tokens. (b', out) = T_C(b, in).
- Terminal state at the public exit and next-ready state are distinct.
  Specify bounded readiness time and admissible future arrival protocol;
  if helpers remain pending, preserve their state and debt rather than reset.
- G_C encloses all outgoing position, velocity, spin, time and retained
  mechanism states. The next component's admissible set must contain the
  transported G_C under the actual mating transform and environmental assumption.
- Include nonvacuity, independently checked entrance witnesses, tolerance
  assumptions and counterexamples for intentionally broken components.
- For feedback: invariant at repeated boundaries and progress; for concurrent
  helpers: explicit joint behavior/interaction constraints, not independent
  per-token assumptions.
- Distinguish model proof, independent executable simulation, and stock hardware
  evidence. Calibrated probability is a separate extension. For n independent
  zero-failure trials the exact one-sided 95% upper failure bound is
  1 - 0.05^(1/n); correlated repeated samples do not establish i.i.d.
  Conditional failure bounds accumulate by a union bound over finite visits.
  Do not promote a stochastic finite-horizon result to deterministic universality.

## Phased physical gates
P0: explicit contract definitions and standard axiom audit, no vacuous domains.
P1: analytic rail model with all admissible inputs, exit and readiness time,
    certified interval propagation; distinct physical validation.
P2: one rocker certificate. Existing samples: 100 simulated passages across
    offsets 0, +/-2, +/-4 mm, both poses, consecutive reentries. Separate
    mass sensitivity 144/144 and locked + very heavy negative controls.
    These discrete tests neither cover a continuum nor qualify stock hardware.
    Source: earlier fixture and receipt in research/vtech/papers/umc-series/rocker
    (staged). Set a candidate inlet domain, explicit readiness interval, hinge
    inertia, friction/contact uncertainty, robust first-exit and valid output,
    and nonvacuity. Validate independently using an actual fabricated or stock
    identified part. Never infer unknown measured parameter values from CAD.
P3: one file/certificate per leaf rail/lift/rocker/merger/sorter/barrel and
    fit/support/mating obligations; identify actual kit part vs custom model.
P4: Lean composition with explicit transformed envelope inclusion, retained state,
    shared ownership, time, energy, feedback invariant, helper progression.
P5: measured conformance and statistical confidence on calibrated uncertainty,
    holdout data, correct dependence treatment; preserve negative controls.
P6: circuit ladder: bit, loop, IF, NOT, AND, OR, NAND, half-adder, two-bit adder,
    carry, JMP, INC, DECJZ, shared memory, fixed interpreter. For each actual
    adjacent compiler crossing test both state and traversals; break a relevant
    route so the result fails. No stock-universality claim before discharge.

## Later gates (remain locked)
Gate 1B 32-bit CPU and RAM/MMIO; Gate 2 general supported C frontend;
Gate 3 visualization and microscope with faithful layout; Gate 4 tic-tac-toe
before numerical kernels, tiny transformer and quantized GPT-2; Gate 5 parallel
cluster and synchronization; Gate 6 artifact evaluation and submission.
Use the existing verified Marbly-8 for the immediate circuit study.

## Mathematical texts and source precedents
- Lee and Seshia, Introduction to Embedded Systems, ch. 2–6:
  https://ptolemy.berkeley.edu/books/leeseshia/
- Lynch, Segala, Vaandrager, Hybrid I/O Automata (2003):
  https://groups.csail.mit.edu/tds/papers/Lynch/LSV-hybrid.pdf
- Benveniste et al., Contracts for System Design (2018):
  https://www.cpsschool.eu/wp-content/uploads/2018/09/main_contracts.pdf
- Brogliato, Nonsmooth Mechanics; Stewart and Trinkle (1996):
  https://www.cse.lehigh.edu/~trink/Papers/STijnme96.pdf
- Immler, Verified Reachability Analysis of Continuous Systems (2015):
  https://saloranta.de/immler/fabian/documents/immler2015reachability.pdf
  (Isabelle/HOL precedents, not an already implemented Lean checker).
- Tang and Althoff, reachset conformance for robotic contact tasks:
  https://arxiv.org/abs/2410.10391
- Lavaei, Soudjani, Abate, Zamani, Automated verification and synthesis of
  stochastic hybrid systems (2022): https://doi.org/10.1016/j.automatica.2022.110617
- Upper stack: Leroy, CompCert backend https://arxiv.org/abs/0902.2137
  and Kami https://adam.chlipala.net/papers/KamiICFP17/.

## Publication and organization
Preserve FUN and FUN Student, Universal Marble Computer book, UMC Stack
paper and student companion, older abstract physical computation/boundary
research, and only if evidence warrants a distinct physical-contract study.
Research contribution is the established concrete certificates and verified
composition, not claiming invention of standard contract-based refinement.
Separate publication source, generated artifact, immutable receipts and runtime.
Every claim references exact source/proof scope and the physical evidence, if any.
