# UMC research

[Submission plan](plans/submissions.md) · [Verification](#verification) · [Earlier editions](editions/README.md) · [Repository map](../docs/RESEARCH-INDEX.md)

Open a title for the paper. Follow the review links for sources, build instructions and proof evidence. Status describes editorial readiness. The mathematical models assume component behavior. No entry certifies commercial hardware.

## Six current papers and reports

| Paper | Pages | Status | Next review |
|---|---:|---|---|
| [One Pin and Its Nearest Neighbour](one-pin/One-Pin.pdf) | 7 | Preprint draft, byline pending | [Confirm authorship and review the paper-only asymptotic](one-pin/README.md) |
| [One Marble, Two Marbles, or a Copier?](one-marble-two-marbles/One-Marble-Two-Marbles.pdf) | 20 | Polished draft | [Check the acyclic wire construction and prepare the anonymous package](one-marble-two-marbles/README.md) |
| [One Wire, Three Marbles](one-wire-three-marbles/One-Wire-Three-Marbles.pdf) | 26 | Major revision | [Audit the reductions, fairness transfer and periodic-strip proof](one-wire-three-marbles/README.md) |
| [When May a Marble Stop?](when-may-a-marble-stop/When-May-a-Marble-Stop.pdf) | 16 | Research draft | [Check complexity claims against the explicit input model](when-may-a-marble-stop/README.md) |
| [Universal Computation in a Marble Run](marble-run-fun/Universal-Computation-in-a-Marble-Run.pdf) | 20 | FUN candidate | [Review shared-bit minimality and the assumptions on parts](marble-run-fun/README.md) |
| [The Verified Stack](compiler-stack/The-Verified-Stack.pdf) | 20 | Compiler technical report | [Separate general refinement theorems from concrete replay evidence](compiler-stack/README.md) |

The original directories for *When May a Marble Stop?* and *Universal Computation in a Marble Run* both use `FUN.pdf`. The reading copies above have distinct filenames.

## Other research manuscripts

| Paper | Status and question | Proof boundary |
|---|---|---|
| [How Much Can Two Visits Compute?](how-much-can-two-visits-compute/How-Much-Can-Two-Visits-Compute.pdf) | 9-page draft on local tables and wiring | [Lean constructions and simulations](how-much-can-two-visits-compute/README.md). Complexity bounds are paper proofs. |
| [What Can a Reset Machine Compute?](reset-machines/What-Can-a-Reset-Machine-Compute.pdf) | 13-page draft on computation exposed by restarts | [Lean policy, simulation and predecessor results](reset-machines/README.md) under the stated reset and interface assumptions. |
| [Computational Power under Changes of Boundary](boundary-spectrum/Computational-Power-under-Changes-of-Boundary.pdf) | 8-page representation theorem draft | [Lean semantic equivalence](boundary-spectrum/README.md) given tests and enumeration data. The computability translation is a paper argument. |
| [Directed Deterministic Gadgets](directed-deterministic-gadgets/Directed-Deterministic-Gadgets.pdf) | 20-page working draft on composition | [Traversal semantics and theorem map](directed-deterministic-gadgets/README.md). Review native reconstructions separately. |
| [One Marble, Two Proofs](shared-toggle/universality/UMC-Universality.pdf) | 19-page foundational manuscript | [Ideal direct compiler and fixed interpreter](shared-toggle/universality/README.md) with extensible memory. |

## Open research

[Cairns grid probe](cairns-2d-probe/README.md) · [One-page verdict](cairns-2d-probe/Verdict.pdf) · [Candidate proof](cairns-2d-probe/drift.md) · [Review queue](cairns-2d-probe/TODO_VERIFY.md)

The candidate decision procedure assumes passive prefixes, an irreducible positive-mean quotient and cycle displacements spanning the plane. It treats subcriticality and critical nonzero drift. The general square-grid conjecture remains open. Zero drift can produce a cycle in the proposed removal procedure.

## Verification

| Manuscript | Status | Checked in Lean 4.24.0 | Paper proofs and external inputs |
|---|---|---|---|
| [One Pin and Its Nearest Neighbour](one-pin/One-Pin.pdf) · [Files](one-pin/README.md) | arXiv-ready note, byline pending | `Pin.noJointFormula` for the empty square lattice and a single origin pin varying over natural numbers. Includes leastness, quadratic barrier, axis obstruction and the additive formula argument. | Physical-addition comparison, nearest-neighbour asymptotic, harmonic measure and extensions. |
| [One Marble, Two Marbles, or a Copier?](one-marble-two-marbles/One-Marble-Two-Marbles.pdf) · [Files](one-marble-two-marbles/README.md) | Polished draft | `Strip.solve_iff` for a base and a repeated layer, promised `NoHoldingStrip` decisions, travelling pair and `Traveller492.universal` on bounded-support tapes. Cyclic halting and wire equivalences, per-input work bound, promise and local emitter. | Regrouping, 13-switch controller, global binary substitution, acyclic dyadic implementation, linear work, planarity and periodic open extension. Source undecidability is external. |
| [One Wire, Three Marbles](one-wire-three-marbles/One-Wire-Three-Marbles.pdf) · [Files](one-wire-three-marbles/README.md) | Major revision | `WatchedForks` on projected contacts only. Certificate, fairness implication, canonical schedules, a fair path and the (1,0) counterexample to simultaneous reset. | Theorems A–D, physical projection and fairness transfer, reductions, component bounds, transients, private-witness lower bound, exact spacing and shift entropy. See the [historical report](one-wire-three-marbles/audit/Referee.pdf). |
| [Entrance protection](when-may-a-marble-stop/README.md) | Research draft | Quotient reductions, executable reset compiler, table size and shortest witnesses. | Complexity classification and resource analysis. |
| [Marble Run FUN](marble-run-fun/README.md) | Research draft | Order discrepancy, direct-read bounds, one-barrel simulation and universal constructions under their model laws. | Architectural scope and relationship to physical parts require review. |
| [Compiler stack](compiler-stack/README.md) | Technical report | General checker and instruction results under explicit premises. | The printed trace and concrete CPU acceptance are executable evidence. A complete compiler chain still needs an instantiated theorem. |
| [Cairns probe](cairns-2d-probe/README.md) | Experiment | Conditional phase subtraction, projected path bound and signed crossing lemmas. | Forcing paths, construction of the strip cover, decision algorithm and feedback arguments. |

### Reproduce the four standalone Lean audits

Use Lean 4.24.0, Python 3.11 or later with assertions enabled, Tectonic with Latin Modern and AMS fonts, and full TeX Live with pdfLaTeX and TikZ. From this directory run the relevant line. Use a temporary checkout if you want to preserve the original PDFs. The Tectonic builds accept `--only-cached` with a populated bundle.

```sh
(cd one-pin && ./build.sh && (cd lean && python3 verify.py) && python3 pins.py)
(cd one-marble-two-marbles && ./build.sh && python3 verify.py && sh test.sh)
(cd one-wire-three-marbles && ./build.sh && (cd lean && python3 verify.py) && python3 audit/replay.py)
(cd cairns-2d-probe && ./build.sh && python3 verify.py && python3 -B probe.py)
```

Each verifier uses fresh objects, trust level zero, warnings as errors and an axiom allowlist of `propext`, `Classical.choice` and `Quot.sound`. Dependency reports can repeat declarations. Regression tests exercise finite examples.

| Receipt | Dependency reports | Remaining human checks |
|---|---|---|
| [One Pin](one-pin/logs/lean.log) | 22/22 standalone. The [original archive](one-pin/logs/verification-archive.log) checked 15 pin and 7 monitor reports. | [Byline and affiliation](one-pin/TODO_VERIFY.md). No unresolved cited theorem pointer. Recheck priority before claiming it. |
| [One Marble](one-marble-two-marbles/logs/lean.log) | 216/216 across 99 distinct files. Core 67 + 19, interpreter 121 + 9. | [Cairns journal text, exact detour attribution, edition matching and priority](one-marble-two-marbles/TODO_VERIFY.md). |
| [One Wire](one-wire-three-marbles/logs/lean.log) | 7/7 projected monitor checks. | [Harel full text, Cairns journal wording, gap-shift comparison and paper-only review](one-wire-three-marbles/TODO_VERIFY.md). The reductions do not rely on the unchecked editions. |
| [Cairns probe](cairns-2d-probe/logs/lean.log) | 12/12 conditional lemmas. | [Journal wording, derivation of geometric hypotheses and independent review](cairns-2d-probe/TODO_VERIFY.md). |

### Reproduce the earlier work

On 30 December 2026 the integrated Lean 4.24.0 audit completed 357 jobs, checked 463 locked files, audited 8,062 theorem declarations and passed 210 named dependency checks. Two parallel compiler jobs exited with code 137. Both passed individually, then the audit completed in the same fresh checkout. These are repository-wide counts for the integrated targets and can overlap the standalone results.

The FUN order suite passed all ten tests and checked 630 two-command histories. All seven entrance-protection replays matched. The compiled stack report reproduced the same extracted text, and its printed tables replayed through crossing 110.

Use the [integrated proof audit](../prior-art/verify_integrity.py) and [entrance tests](../prior-art/protection-experiments/README.md) for the earlier formal developments. The [FUN order experiment](shared-toggle/discrepancy/README.md) has a separate test suite. The [compiler guide](compiler-stack/README.md) gives the isolated report rebuild and compares the full printed trace.

```sh
(cd ../prior-art && LEAN_NUM_THREADS=1 python3 verify_integrity.py && python3 protection-experiments/run.py)
(cd ../prior-art && python3 boundary-spectrum/replay.py && sh changing-boundaries/check.sh)
(cd shared-toggle/discrepancy && bash check.sh)
python3 vtech/papers/umc-series/technical/verify_printed_pdf.py
```

If parallel compilation stops at `RegisterFlagLogic` or `ResourceComparison`, retry the targets separately in the same build directory. The final command rechecks the source lock, axiom reports and dependency obligations.

```sh
(
  set -e
  cd ../prior-art
  export LEAN_NUM_THREADS=1
  lake build RegisterFlagLogic
  lake build ResourceComparison
  python3 verify_integrity.py --incremental
)
```

### Maintaining the collection

Keep the existing source trees, verification manifests and build paths intact. For earlier works, edit and rebuild in the source directory linked by the guide. Refresh the named reading copy from that output. The working draft of Directed Deterministic Gadgets has its own [build command](directed-deterministic-gadgets/build.sh). Run `python3 verify_catalog.py` with Poppler installed to check local links, PDF readability and byte equality against the original files.

## Companion works and teaching editions

[Entrance protection student guide](when-may-a-marble-stop/Where-Does-the-Machine-End.pdf) · [Marble Run FUN student guide](marble-run-fun/Student-Guide.pdf) · [Earlier papers and student editions](editions/README.md)

| Work | Recorded scope and build notes |
|---|---|
| [Follow the Marble](shared-toggle/PAPER.md) | Early latch account. The formal development appears in One Marble, Two Proofs above. |
| [One Arm Is Enough](shared-toggle/one-arm/One-Arm.pdf) · [After Left Comes Right](shared-toggle/relay/After-Left-Comes-Right.pdf) | [Conditional one-arm substitution](shared-toggle/one-arm/README.md) and [two-barrel shared bit](shared-toggle/relay/README.md) under assumed transport. |
| [Two Meetings at a Barrel](shared-toggle/one-barrel/Two-Meetings.pdf) · [Manuscript](shared-toggle/one-barrel/Manuscript.md) | [One-barrel network semantics](shared-toggle/one-barrel/README.md). Related notes on [conditional decrement](shared-toggle/one-barrel/DECJZ.md), [feedback](shared-toggle/one-barrel/DECJZ-FEEDBACK.md), [cost](shared-toggle/one-barrel/DECJZ-COUNT.md) and [sorters](shared-toggle/one-barrel/SORTER-NECESSITY.md). |
| [Verified stack booklet](verified-stack/UMC-Booklet.pdf) · [Von-Marble, Vol. 1](vtech/papers/stack-student/vol-01/UMC-Stack-Student-Vol-01.pdf) | [Gate-specific refinement evidence](verified-stack/README.md) and [four-opcode bit slice](vtech/papers/stack-student/vol-01/README.md). Executed receipt checks alone do not prove the concrete instance in Lean. |
| [Fixed Wiring](vtech/papers/umc-course/Universal-Marble-Computer-Fixed-Wiring.pdf) · [Interactive](vtech/papers/umc-course/Universal-Marble-Computer-Interactive.pdf) · [Course](vtech/papers/umc-course/Universal-Marble-Computer.pdf) · [Earlier edition](vtech/papers/umc-course/editions/2026-12-25/Universal-Marble-Computer.pdf) · [Student edition](vtech/papers/umc-student/Universal-Marble-Computer.pdf) | [Course sources and tests](vtech/papers/umc-course/README.md) and [student trace replay](vtech/papers/umc-student/README.md). Expositions of existing models. |
| Two-bit adder [v1](vtech/papers/two-bit-adder/UMC-Two-Bit-Adder-Student.pdf) · [v2](vtech/papers/two-bit-adder/UMC-Two-Bit-Adder-Student-v2.pdf) · [v3](vtech/papers/two-bit-adder/UMC-Two-Bit-Adder-Student-v3.pdf) · [v4](vtech/papers/two-bit-adder/UMC-Two-Bit-Adder-Student-v4.pdf) | [Placed model and trace](vtech/papers/two-bit-adder/README.md). No additional Lean claim. |
| [The Marble Adder](vtech/papers/umc-series/book1/UMC-Book-1-The-Marble-Adder.pdf) · [Why Marble Computers Are Universal](vtech/papers/umc-series/book2/UMC-Book-2-Why-Marble-Computers-Are-Universal.pdf) · [Technical report](vtech/papers/umc-series/technical/UMC-Technical-Report-The-Verified-Stack.pdf) · [Rocker test sheet](vtech/papers/umc-series/rocker/UMC-Rocker-Prototype-Test-Sheet.pdf) | [Teaching series, trace checks and prototype simulations](vtech/papers/umc-series/README.md). No whole-book or hardware certification. |
