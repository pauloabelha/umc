# The UMC verified stack

**Status as of 26 December 2026.** One recursive component language, one
hardware IR and explicit refinement contracts. Tic-tac-toe is the first
end-to-end acceptance application; GPT-2 inference is the eventual
north star. No Doom milestone, no parallel-core shortcut before the
single-core contracts close.

[Master execution gates](EXECUTION-GATES.md) · [Gate 0 evidence and proof map](GATE0-EVIDENCE.md) · [Gate 1 evidence (open)](GATE1-EVIDENCE.md) · [word arithmetic and memory](GATE1-WORDS.md) · [live checklist](CHECKLIST.md) · [Gate 1A CPU evidence](GATE1A-EVIDENCE.md).

## Principal documents

| Document | Purpose | Canonical source |
|---|---|---|
| **Universal Computation in a Marble Run: Two Meetings at a Barrel** | FUN submission candidate: restricted seven-site construction/minimality, conditional universality, related work | [FUN](../../prior-art/marble-rush-fun-edition/README.md) |
| **Marble Rush FUN Student — expanded reading edition** | Gentle rigorous derivation of the same mathematical construction, 64 pages | [Student](../../prior-art/marble-rush-student-expanded-edition/README.md) |
| **Universal Marble Computer: Fixed-Wiring Edition** | 54-page student course, from one rocker through INC, DEC, DECJZ and the stack | [Course](../vtech/papers/umc-course/README.md) · [PDF](../vtech/papers/umc-course/Universal-Marble-Computer-Fixed-Wiring.pdf) |
| **The Universal Marble Computer: from a bit to a program** | Historical engineering booklet, compiler and debugger | [Booklet PDF](UMC-Booklet.pdf) · [source](UMC-Booklet.md) |

The FUN/student versions develop the existing mathematical results, not
the whole engineering vision. Older editions remain in Git history and
their original directories; no deletion or duplicate PDF is needed.

## Proof/module registry

| Layer | Canonical module/evidence | Current status |
|---|---|---|
| MarbleC → Marbly | [compiler](https://github.com/pauloabelha/umc/blob/65475cf500e14c57034f4ea200ef85757c41625a/research/vtech/lab/marblec.mjs); [ROM tests](https://github.com/pauloabelha/umc/blob/65475cf500e14c57034f4ea200ef85757c41625a/research/vtech/lab/test-game-rom-contract.mjs) | Bounded C-like bit/word DSL; source maps, 816 small tests, 81,360 instruction-interpreter boundary cases. Not C99 or verified source compiler. |
| Marbly → MarbleCore | [existing bit CPU](https://github.com/pauloabelha/umc/blob/65475cf500e14c57034f4ea200ef85757c41625a/research/vtech/lab/BIT-CPU.md) | TGL/TEST/JMP/HALT; fixed wiring, stored ROM. Bit-addressed Reg(w) proved; literal isolated ripple addition and bounded RAM tested/proved. The separate 16-opcode Marbly-8 CPU is Gate 1A closed under the static artifact and VTech-Net contracts; Gate 1B and full verified C frontend remain open. |
| UMC-IR | [Network](../../prior-art/Network.lean), [Certificate](../../prior-art/Certificate.lean), [Common](../../prior-art/Common.lean), [HierarchicalReceipt](../../prior-art/HierarchicalReceipt.lean), [ScopedHierarchy](../../prior-art/ScopedHierarchy.lean), [TypedElaboration](../../prior-art/TypedElaboration.lean), [FlatImport](../../prior-art/FlatImport.lean) | Typed hierarchical elaboration, exact flat receipt equality, balanced arbitrary S/L import and first-positive checkpoint verification are kernel-checked; full concrete game table and receipt executable validation. |
| Ideal universality | [One Marble, Two Proofs](../shared-toggle/universality/README.md), [DirectObservable](../../prior-art/DirectObservable.lean), [UMCObservable](../../prior-art/UMCObservable.lean) | Ideal direct compiler and fixed interpreter with extensible memory; not a physically finite universal machine. |
| VTech-Net | [OneBarrel](../shared-toggle/universality/OneBarrel.lean), [OneBarrelSimulation](../shared-toggle/universality/OneBarrelSimulation.lean), [direct](../shared-toggle/universality/OneBarrelDirect.lean), [fixed](../shared-toggle/universality/OneBarrelFixed.lean), [OneBarrelBatch](../shared-toggle/universality/OneBarrelBatch.lean), [Passage](../shared-toggle/universality/Passage.lean), [one-barrel proof index](../shared-toggle/one-barrel/README.md), [Receipt adapter](../../prior-art/OneBarrelReceiptAdapter.lean), [Boundary adapter](../../prior-art/OneBarrelBoundaryAdapter.lean), [External certificate](../../prior-art/FullImportCheck.lean) | Conditional all-order native room refinement now linked to typed hierarchy and external receipt checker; exact finite contact-debt accounting. Actual stock part qualification remains open. |
| Restricted minimum / arithmetic | [Phase proofs](../shared-toggle/one-barrel/README.md), [DECJZ](../shared-toggle/one-barrel/DECJZ.md), [feedback cost](../shared-toggle/one-barrel/DECJZ-COUNT.md) | Restricted component-count lower bound and separate direct DECJZ; combined shared writable register still open. |
| VTech-Geom | [stock evidence](../shared-toggle/STOCK.md), [layout proof](https://github.com/pauloabelha/umc/tree/65475cf500e14c57034f4ea200ef85757c41625a/research/vtech/layout-proof), [compact routing](https://github.com/pauloabelha/umc/blob/65475cf500e14c57034f4ea200ef85757c41625a/research/vtech/lab/COMPACT-LANES.md) | Discrete centreline proofs, custom collision simulations; stock M-56 far handoff/M-18 reset failed. No fitted game. |
| UMC-View | [Workshop](https://github.com/pauloabelha/umc/blob/65475cf500e14c57034f4ea200ef85757c41625a/research/vtech/lab/WORKSHOP-REFINEMENT.md) · [Zoom evidence](https://github.com/pauloabelha/umc/blob/014391cefcf0c93db9581466ad5cf7d2f9ac229e/research/vtech/lab/GATE0-ZOOM.md) · [preview](https://umc-nhdnmfv3t-pauloabelhas-projects.vercel.app/) | 16 tabs, native modeled top geometry, actual game with independent lower event engine, five-schedule paused instruction Zoom; explicit stock geometry blocker. |

[Phase 1 proof scope and replay](../../prior-art/PHASE1-RECEIPTS.md) ·
[Lean build receipt](../../prior-art/phase1-receipt-build.txt) ·
[Existing prior-art proof library](../../prior-art/README.md).

## Separate abstract research papers

Keep these manuscripts independent of the Marble Rush submission. The
pinned pre-integration snapshot is [2f4d19b9](https://github.com/pauloabelha/umc/tree/2f4d19b9d8f7de0ae236949ccd9462225a02a00f),
which includes results not present on every experimental branch.

| Named paper | Result | Canonical paper and proof index |
|---|---|---|
| **When May a Marble Stop? Entrance Protection and Directed Label Cut** | Uniform protection vs fixed-start hardness, exact minimum-label-cut equivalence and witness bounds | [paper](https://github.com/pauloabelha/umc/tree/2f4d19b9d8f7de0ae236949ccd9462225a02a00f/prior-art/fun-label-cut-edition) · [proofs](https://github.com/pauloabelha/umc/tree/2f4d19b9d8f7de0ae236949ccd9462225a02a00f/prior-art/label-cut) |
| **How Much Can Two Visits Compute?** | Two-state two-visit bipartite cover; PSPACE-completeness at three visits or three states under its model | [paper and proof map](https://github.com/pauloabelha/umc/tree/2f4d19b9d8f7de0ae236949ccd9462225a02a00f/prior-art/short-call-edition) |
| **What Can a Reset Machine Compute?** | Full reset, changing boundaries, reverse-volume and injectivity obstructions | [paper and proof map](https://github.com/pauloabelha/umc/tree/2f4d19b9d8f7de0ae236949ccd9462225a02a00f/prior-art/changing-boundaries) |
| **Computational Power under Changes of Boundary** | Effective safety-spectrum representation, singleton decidability and pair alternation | [paper and proof map](https://github.com/pauloabelha/umc/tree/2f4d19b9d8f7de0ae236949ccd9462225a02a00f/prior-art/boundary-spectrum) |

These are formal model results, not stock-kit mechanical demonstrations.
The named prior-art index also separates source-faithful reconstructions
of Bickford, Pitt and Ani from new UMC work. Keep future papers narrow and
name each new contribution only after its theorem and novelty checks.

## Gates, in order

The detailed [master execution gates](EXECUTION-GATES.md) supersede the
previous abbreviated sequence. The completed conditional [Gate 0 evidence](GATE0-EVIDENCE.md)
explains what has been validated and its assumptions; no physical stock
qualification or full source compiler correctness is implied.

The [constitution](../../CONSTITUTION.md) governs every gate.

The [main-integration proof review](evidence/main-integration-2026-12-26/REVIEW.md) explicitly separates source-domain witnesses, theorem statements, independent observations and conditional hardware contracts. All prior papers and the Gate 1A snapshot remain preserved.
