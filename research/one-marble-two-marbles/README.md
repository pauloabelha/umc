# One Marble, Two Marbles, or a Copier?

**Polished draft.** [Manuscript](One-Marble-Two-Marbles.pdf) · [LaTeX](One-Marble-Two-Marbles.tex) · [Source checks and open items](TODO_VERIFY.md)

The opening puzzle and the cut comparison are on pages 1–5. The two travellers and the central controller are on pages 6–7. For the connection to unary networks, start with Figure 3 on page 8. Figure 5 on page 12 follows the checker through a typical layer and the root. Appendix B isolates planarity. Appendix D isolates periodicity. The last appendix specifies the coverage of the machine proofs.

## Rebuild

From the unpacked directory on a POSIX system with Python 3.10 or later, Lean 4.24.0 and a full TeX Live installation, run any of the following independently.

```sh
python3 verify.py --main-only
python3 verify.py
sh test.sh
sh build.sh
```

The first command checks the core. The second includes the separate fixed interpreter. Lean needs its standard library only. The checkers build in fresh temporary directories, without downloading a dependency or using an old Lean object. Set JOBS=1 to limit parallelism. Tests use Python's standard library. The TeX build uses pdfLaTeX and TikZ with the included LIPIcs class. No shell escape is needed. See the [Lean receipt](logs/lean.log), [test output](logs/tests.log) and [final TeX pass](logs/latex.log). The disabled shell-escape notice is expected. All input figures are already in PDF or TikZ form. The LIPIcs class is vendored without edits.

## Scope of the audit

| Claim | What to inspect |
|---|---|
| One material, fixed whole batches | lean/Projection.lean, Preload.lean, Cuts.lean, Dead.lean, Recur.lean, Escape.lean and Decide.lean. Strip.solve_iff covers the executable algorithm for descriptions with one base and one repeated layer. |
| Many materials without holding | lean/NoHolding.lean and NoHoldingStrip.lean. Agreement across fair schedules is a hypothesis. |
| Two travellers | lean/Travellers.lean and lean/line492/Traveller492.lean. Travellers.simulation checks the seven-contact simulation. Traveller492.universal covers the fixed 492-address interpreter for each schedule and supplied finite tape bound. See lean/line492/README.md and manifest.json for source provenance. |
| The negative result | lean/Machine.lean, Tableau.lean, Tiles.lean and Grid.lean compile a machine to digit tests. Dilate.lean, Strong.lean, Production.lean, StrongProduction.lean and StrongWire.lean handle counts and executions. StrongProduction.machine covers closed cyclic halting. StrongWire.machine and StrongWire.all_runs cover the open cyclic checker, its promise and a finite bound for each input. |
| Replacing cyclic parts | lean/Emitter.lean covers a local count construction. Graph-wide substitution, dyadic acyclicity, the linear contact estimate, the central controller, the planar layout and the fully periodic open extensions are paper arguments. |

Lean proves equivalences with a specified Turing-machine semantics. The undecidability of the source problem is the standard external theorem. The clean builds check 31 and 69 modules with Travellers.lean in common. Their 67 + 121 embedded reports and 19 + 9 additional named reports use only propext, Classical.choice and Quot.sound. These 216 reports include repeated declarations. They do not verify commercial parts, travel physics, assembly, power or a finite physical realisation of an unbounded tape.

## Falsification tests

The command `sh test.sh` runs all scripts in order. The log distinguishes finite completions from runs cut off at a test limit. The latter cannot certify divergence. The scalar cut error and the designated-marble error are deliberate negative controls. The controller simulator compares the instruction and result with a direct model. The counter directory includes earlier alternative implementations for comparison. The main paper uses cyclic_meter.py and dyadic.py. The fully periodic variants are in periodic.py. For this last test all exit and site counts are compared across three translated starts and three schedules, including the contracting tail.

The non-promise classification in the separate One-Wire-Three-Marbles draft is outside this Lean development. The manuscript uses an anonymous byline. The archive retains source provenance, including an identifiable repository in the interpreter manifest, and should not be treated as anonymised supplementary material.
