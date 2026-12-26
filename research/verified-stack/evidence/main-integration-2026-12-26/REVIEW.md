# Main integration: statement and definition audit

Separate source preservation, kernel trust, actual mathematical
statements, and model-to-hardware evidence. A successful Lean build
establishes only the checked statements, not the intended
interpretation of every definition.

## Critical proof families

| Family | Statement | Non-vacuity / negative control | Remaining boundary |
|---|---|---|---|
| Direct universality | Arbitrary finite binary source table, independent tape/cursor observation, halting iff, divergence, finite prefix | Concrete writer and never-halting source, UniversalityWitness.native_writes and native_never_stuck over actual pair | Extensible abstract memory, conditional mechanics |
| Fixed interpreter | Seven.universal, finite_universal, and one-barrel universal transfer a bounded initial binary tape to a fixed interpreter; termination checked before decoding | Seven.Examples.two_programs, no_halt; finite nonblank tape witness | Physical kit and effective external encoding only where separately established |
| Boundary spectrum | exact_representation is an iff for Table and SpectrumData under enumeration data and port premises | construct_correct builds the table; separate label-cut family has LabelCutGap.quotient_gap_realized and empty_quotient_not_equal | Lean Type alone does not assert computability; empty port type satisfies spaced-port predicate vacuously, so nonempty and two distinct ports are application conditions |
| Typed elaboration and native | flatten_sound, blueprint_first, native receipt adapter preserve actual route events and return debt | ProofDomainChecks names accepted and rejected exact small witnesses; actual 136-site import accepted; a severed carry fails | Giant artifact validation is executable and conditional, not a kernel proof of a particular physical assembly |
| CPU source and representation | instruction_honesty_progress / instruction_native operate from static accepted graph and legal state, not a dynamic receipt | Marbly8DomainWitness covers every byte/opcode/PC; HALT distinct from capacity; independent observer checks | Concrete 37,568-site certificate validated by executable checks; a Lean theorem about accepted inputs is not an unconditional theorem of concrete kernel acceptance |
| Physical contracts | Contract requires inhabited admission and some outcome at each admitted input; reuse includes progress of handoff | Toggle example, early-return rejection, stale-bit rejection, incompatible envelopes; exact model residual/holdout failures retained | Actual hybrid dynamics, tolerances, stock conformance, schedule admissibility remain empirical obligations |

## Two specific hazards

1. A legacy 28-row native table theorem formerly relied on compiler-trusted
   native_decide (Lean.ofReduceBool, Lean.trustCompiler). It has
   been rewritten as a consequence of the 28 already kernel-checked row
   proofs. The emitted #eval remains a diagnostic only. Historical logs
   remain historical, not fresh audit claims.
2. Total raw cursor decoding deliberately maps other negative values to a
   fallback fault. rawValid rejects those inputs before checked
   execution. The new named malformed-input and distinct-terminal lemmas
   demonstrate the distinction. Do not expose total fallback as valid
   transport or acceptance.

## Method

source_audit.py inventories every tracked Lean source, records exact
SHA-256 and lexical triage for direct axiom declarations, sorry/admit,
compiler trust, literal vacuous syntax. Identifier uses of admit in the
mechanical contract and boundary capacity are not tactics. This scan cannot
discover a semantic equivalence hidden inside an arbitrary definition.

StatementScanBody.lean classifies elaborated theorem premise and
conclusion syntax: literal False premise, literal True conclusion,
literal True disjunct and syntactically reflexive equality. The result
is a review list, not a semantic verdict. run_audits.py reuses the
disjoint compiled module-origin inventories, checks theorem and opaque
axioms, and runs the statement scan. Historical experimental projects
that are not in these configured libraries remain source-reviewed but
are not counted as freshly kernel-audited modules. The mechanics library
has a separate, complete 21-module standalone audit. The definition
of done for future new proof families should include explicit admitted
witness, rejected witness, meaningful result/observer, dependency audit,
and independent validation of any physical or effective-computation assumptions.

## Reproduce

From a clean checkout with Lean 4.24.0 and Node 20+:

1. Enter prior-art; build ResourceComparison in isolation if memory requires
   it, then run lake build and python verify_integrity.py --incremental.
   The exact changed lock entries are in lock-reconciliation.json. No
   unaffected lock was regenerated.
2. Build UMCUniversality, MinskyCell and SignedPrefix in the same package. From the root
   run python research/verified-stack/evidence/main-integration-2026-12-26/run_audits.py
   and source_audit.py in that directory.
3. Run npm ci, npm test, npm run build, npm run test:gpu-schema.
   Run node research/vtech/lab/vertical-slices/test-bit.mjs and
   node research/vtech/papers/umc-course/primitives/test-two-bit.mjs.
4. Run python research/vtech/mechanics-contracts/verify_proofs.py with
   Lean 4.24.0 on PATH (or --lean path/to/lean).
5. Generate the concrete CPU certificates with node
   research/vtech/lab/test-marbly8.mjs OUTPUT_DIRECTORY, compare the four
   hashes in the immutable 26 December integration summary, and run
   prior-art/CheckMarbly8CanonicalCommand.lean via lake env lean --run
   with circuit.json, layout.json, and the pinned structural-ram/callers.json.
   This is actual executable acceptance, not a kernel-level reduction
   of the entire 37,568-site data term.

## Verified outcome

The preservation-first candidate passed a fresh build of the previous
proof package (345 jobs) and the hardened build (350 jobs, 456 locked
files, 8,062 PriorArt/MarbleCore theorem declarations, 208 dependency
checks). All four disjoint module-origin audits passed: 368 modules,
11,257 theorem declarations and zero opaque definitions. All use only
standard Lean axioms. The 187 named mechanical theorems are separately
checked, not added to the namespace declaration total.

The elaborated statement scan flagged 159 reflexive equalities. All are
generated supporting decidable-equality, equation or congruence lemmas
(154+3 generated proof names, two congr_simp lemmas). No literal False
premise, True conclusion or Or True conclusion was flagged. The lexical
inventory covered 514 Lean source files: 11 uses of the word admit are
predicate names, not proof escape tactics. These are useful filters,
not a decision procedure for semantic vacuity. The substantive witness
and decoder theorems address the critical interfaces in the table.

The exact CPU graph, layout, receipts and RAM projection reproduced all
four earlier SHA-256s; 2,969 instruction cases, ten schedule replays and
32 native microscope checks passed. The standalone observer check
accepted all 16 distinct PCs, 16×12 ROM fields and 10 command banks.
The new representation_injective and observed_progress theorems prove
the independent decoder round trip and observable result, so an accepted
representation cannot collapse two different legal states. The
concrete giant static certificate remains executable translation
validation, not an unconditional concrete kernel proof.

The 143 runtime tests, 13 bit-slice tests, 1,632 two-switch progression
runs and four GPU schema tests passed, and the production bundle built.
The visual engine and physical qualification remain unchanged.
