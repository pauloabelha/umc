# Current edition: Small steps toward universality (26 December 2026)

The current 51-page book follows bit → loop → modulo four → INC → DEC →
forgotten path → DECJZ → shared switch and two meetings at a barrel, before
the programmed gates and compiler stack. The separate direct two-switch
tests cover 1,632 modeled runs across 102 schedule policies/seeds,
9,384 ideal visits and 20,701 native contacts. See EDITION.md and primitives/.
The original 43-page edition is preserved in editions/2026-12-25/.

The model remains conditional; neither stock two-marble nor k-marble
threshold behavior nor whole-assembly fit is proved. No proof sources,
compiler engines, or earlier research manuscripts were modified by
this pedagogical edition.

## Earlier edition description (preserved for provenance)

# Universal Marble Computer — sequential student course
43 pages. The reader progresses in the order Paulo requested: motivation and prior art, bit, loop, NOT, AND, OR, NAND, IF, two-bit adder, jump, INC, DECJZ, universality.

## Reproduction
Run Node.js (tested 24.24.0) and Python 3 with ReportLab, DejaVu fonts and Inter.

```sh
node generate_receipts.mjs
python replay_receipts.py
python verify_room_story.py
node component_index.mjs
python build.py
```

Each lesson has its own source file under `lessons/`. The engine snapshot includes the actual staged MarbleC compiler, bit ISA, ideal UMC-IR builder, native VTech-Net executor and strict adjacent-layer adapters. The independent source interpreter does not execute the compiler's output; its final state is checked against the Marbly executor. Every architectural checkpoint and full retained UMC state is then checked by the existing harness; all crossings and retained boundary states are checked against three independently executed native schedules. The jump is authored in Marbly because the source subset has no goto. These tests do not certify the complete compiler for arbitrary source programs.

The recursive component edition teaches leaf/composite ownership separately from directed wiring. The read-only component index is reconstructed from the actual CPU builder and native seven-device template; it checks all 11 representative flat wire arrays, 8,594 ideal visits and 600 recorded contact entries (including overlapping excerpts), mapping native contacts to their existing component instance and local route. It does not change compiler or execution semantics.

The entire representative wire table, initial bits, local event sequence and native first-contact excerpts are in receipts.json. `replay_receipts.py` independently reconstructs the selected examples from arrays and checks data and native contact-cost accounting. RoomStory.lean uses the exact local OneBarrel definition from the original proof; room-story-lean.txt records its executable trace, checked by the independent physical-pose replay. The two manuscript links are pinned. The 3D images show earlier dedicated prototype models, explicitly distinct from the compiled CPU. No stock qualification, physical experiments, or stock-kit universality claim is made.

The current course was prepared from the local staged UMC vertical slices and a working tree based on bd75b08af2a72849e4d1342ca9477c4582770640. Some relevant files were staged/local; the exact copies in engine/ are the authority, not an assertion that all are on that commit. Preserve the earlier three-volume series and FUN/student manuscripts. This is a new course, not a replacement of the mathematical papers.

The earlier edition is retained locally. The source identifiers for the original shared-switch proof and runtime (including RoomStory.lean and room-topology.mjs) are unchanged. Student-facing terminology uses component consistently.
