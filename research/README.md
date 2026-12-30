# UMC research

Each paper has its own source, PDF, proof boundary and build instructions. Status describes editorial readiness. The proofs model abstract machines. None of these builds establishes the physics of a commercial marble run.

## Manuscripts and verification

| Manuscript | Status | Checked in Lean 4.24.0 | Paper proofs and external inputs |
|---|---|---|---|
| [One Pin and Its Nearest Neighbour](one-pin/One-Pin.pdf) · [Files](one-pin/README.md) | arXiv-ready note, byline pending | `Pin.noJointFormula` for the empty square lattice and a single origin pin varying over natural numbers. Includes leastness, quadratic barrier, axis obstruction and the additive formula argument. | Physical-addition comparison, nearest-neighbour asymptotic, harmonic measure and extensions. |
| [One Marble, Two Marbles, or a Copier?](one-marble-two-marbles/One-Marble-Two-Marbles.pdf) · [Files](one-marble-two-marbles/README.md) | Polished draft | `Strip.solve_iff` for a base and a repeated layer, promised `NoHoldingStrip` decisions, travelling pair and `Traveller492.universal` on bounded-support tapes. Cyclic halting and wire equivalences, per-input work bound, promise and local emitter. | Regrouping, 13-switch controller, global binary substitution, acyclic dyadic implementation, linear work, planarity and periodic open extension. Source undecidability is external. |
| [One Wire, Three Marbles](one-wire-three-marbles/One-Wire-Three-Marbles.pdf) · [Files](one-wire-three-marbles/README.md) | Major revision | `WatchedForks` on projected contacts only. Certificate, fairness implication, canonical schedules, a fair path and the (1,0) counterexample to simultaneous reset. | Theorems A–D, physical projection and fairness transfer, reductions, component bounds, transients, private-witness lower bound, exact spacing and shift entropy. See the [historical report](one-wire-three-marbles/audit/Referee.pdf). |

## Rebuild from this directory

Use Lean 4.24.0, Python 3.11 or later with assertions enabled, Tectonic with Latin Modern and AMS fonts for the two notes, and full TeX Live with pdfLaTeX and TikZ for the middle paper. The two Tectonic scripts accept `--only-cached` with a populated bundle.

```sh
(cd one-pin && ./build.sh && (cd lean && python3 verify.py) && python3 pins.py)
(cd one-marble-two-marbles && ./build.sh && python3 verify.py && sh test.sh)
(cd one-wire-three-marbles && ./build.sh && (cd lean && python3 verify.py) && python3 audit/replay.py)
```

Each verifier uses fresh objects, trust level zero, warnings as errors and an axiom allowlist of `propext`, `Classical.choice` and `Quot.sound`. Counts refer to dependency reports and can repeat declarations. Regression tests exercise finite examples.

| Receipt | Dependency reports | Remaining human checks |
|---|---|---|
| [One Pin](one-pin/logs/lean.log) | 22/22 standalone. The [original archive](one-pin/logs/verification-archive.log) checked 15 pin and 7 monitor reports. | [Byline and affiliation](one-pin/TODO_VERIFY.md). No unresolved cited theorem pointer. Recheck priority before claiming it. |
| [One Marble](one-marble-two-marbles/logs/lean.log) | 216/216 across 99 distinct files. Core 67 + 19, interpreter 121 + 9. | [Cairns journal text, exact detour attribution, edition matching and priority](one-marble-two-marbles/TODO_VERIFY.md). |
| [One Wire](one-wire-three-marbles/logs/lean.log) | 7/7 projected monitor checks. | [Harel full text, Cairns journal wording, gap-shift comparison and paper-only review](one-wire-three-marbles/TODO_VERIFY.md). The reductions do not rely on the unchecked editions. |

## Existing manuscripts and teaching editions

These are separate drafts and technical records. The scopes below come from their own documentation. Their builds were outside this three-paper audit. Follow the linked project notes for reproduction.

| Work | Recorded scope and build notes |
|---|---|
| [Follow the Marble](shared-toggle/PAPER.md) · [One Marble, Two Proofs](shared-toggle/universality/UMC-Universality.pdf) | Early latch account and [ideal direct compiler and fixed interpreter](shared-toggle/universality/README.md). |
| [One Arm Is Enough](shared-toggle/one-arm/One-Arm.pdf) · [After Left Comes Right](shared-toggle/relay/After-Left-Comes-Right.pdf) | [Conditional one-arm substitution](shared-toggle/one-arm/README.md) and [two-barrel shared bit](shared-toggle/relay/README.md) under assumed transport. |
| [Two Meetings at a Barrel](shared-toggle/one-barrel/Two-Meetings.pdf) · [Manuscript](shared-toggle/one-barrel/Manuscript.md) | [One-barrel network semantics](shared-toggle/one-barrel/README.md). Related notes on [conditional decrement](shared-toggle/one-barrel/DECJZ.md), [feedback](shared-toggle/one-barrel/DECJZ-FEEDBACK.md), [cost](shared-toggle/one-barrel/DECJZ-COUNT.md) and [sorters](shared-toggle/one-barrel/SORTER-NECESSITY.md). |
| [Verified stack booklet](verified-stack/UMC-Booklet.pdf) · [Von-Marble, Vol. 1](vtech/papers/stack-student/vol-01/UMC-Stack-Student-Vol-01.pdf) | [Gate-specific refinement evidence](verified-stack/README.md) and [four-opcode bit slice](vtech/papers/stack-student/vol-01/README.md). Executed receipt checks alone do not prove the concrete instance in Lean. |
| [Fixed Wiring](vtech/papers/umc-course/Universal-Marble-Computer-Fixed-Wiring.pdf) · [Interactive](vtech/papers/umc-course/Universal-Marble-Computer-Interactive.pdf) · [Course](vtech/papers/umc-course/Universal-Marble-Computer.pdf) · [Earlier edition](vtech/papers/umc-course/editions/2026-12-25/Universal-Marble-Computer.pdf) · [Student edition](vtech/papers/umc-student/Universal-Marble-Computer.pdf) | [Course sources and tests](vtech/papers/umc-course/README.md) and [student trace replay](vtech/papers/umc-student/README.md). Expositions of existing models. |
| Two-bit adder [v1](vtech/papers/two-bit-adder/UMC-Two-Bit-Adder-Student.pdf) · [v2](vtech/papers/two-bit-adder/UMC-Two-Bit-Adder-Student-v2.pdf) · [v3](vtech/papers/two-bit-adder/UMC-Two-Bit-Adder-Student-v3.pdf) · [v4](vtech/papers/two-bit-adder/UMC-Two-Bit-Adder-Student-v4.pdf) | [Placed model and trace](vtech/papers/two-bit-adder/README.md). No additional Lean claim. |
| [The Marble Adder](vtech/papers/umc-series/book1/UMC-Book-1-The-Marble-Adder.pdf) · [Why Marble Computers Are Universal](vtech/papers/umc-series/book2/UMC-Book-2-Why-Marble-Computers-Are-Universal.pdf) · [Technical report](vtech/papers/umc-series/technical/UMC-Technical-Report-The-Verified-Stack.pdf) · [Rocker test sheet](vtech/papers/umc-series/rocker/UMC-Rocker-Prototype-Test-Sheet.pdf) | [Teaching series, trace checks and prototype simulations](vtech/papers/umc-series/README.md). No whole-book or hardware certification. |

The [repository map](../docs/RESEARCH-INDEX.md) also lists work outside this directory, including [When May a Marble Stop?](../prior-art/fun-label-cut-edition/FUN.tex).
