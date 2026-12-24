# The UMC verified stack

**Status as of 24 December 2026.** One recursive component language, one
hardware IR and explicit refinement contracts. Tic-tac-toe is the first
end-to-end acceptance application; GPT-2 inference is the eventual
north star. No Doom milestone, no parallel-core shortcut before the
single-core contracts close.

## Three principal documents

| Document | Purpose | Canonical source |
|---|---|---|
| **Universal Computation in a Marble Run: Two Meetings at a Barrel** | FUN submission candidate: restricted seven-site construction/minimality, conditional universality, related work | [FUN](../../prior-art/marble-rush-fun-edition/README.md) |
| **Marble Rush FUN Student — expanded reading edition** | Gentle rigorous derivation of the same mathematical construction, 64 pages | [Student](../../prior-art/marble-rush-student-expanded-edition/README.md) |
| **The Universal Marble Computer: from a bit to a program** | Living engineering booklet, compiler and debugger, linked to proof and evidence | [Booklet PDF](UMC-Booklet.pdf) · [source](UMC-Booklet.md) |

The FUN/student versions develop the existing mathematical results, not
the whole engineering vision. Older editions remain in Git history and
their original directories; no deletion or duplicate PDF is needed.

## Proof/module registry

| Layer | Canonical module/evidence | Current status |
|---|---|---|
| MarbleC → Marbly | [compiler](https://github.com/pauloabelha/umc/blob/65475cf500e14c57034f4ea200ef85757c41625a/research/vtech/lab/marblec.mjs); [ROM tests](https://github.com/pauloabelha/umc/blob/65475cf500e14c57034f4ea200ef85757c41625a/research/vtech/lab/test-game-rom-contract.mjs) | Bounded C-like bit/word DSL; source maps, 816 small tests, 81,360 instruction-interpreter boundary cases. Not C99 or verified source compiler. |
| Marbly → MarbleCore | [existing bit CPU](https://github.com/pauloabelha/umc/blob/65475cf500e14c57034f4ea200ef85757c41625a/research/vtech/lab/BIT-CPU.md) | TGL/TEST/JMP/HALT; fixed wiring, stored ROM. Reg8/32, general ALU, TreeRAM and formal compiler bridge open. |
| UMC-IR | [Network](../../prior-art/Network.lean), [Certificate](../../prior-art/Certificate.lean), [Common](../../prior-art/Common.lean), [HierarchicalReceipt](../../prior-art/HierarchicalReceipt.lean), [ScopedHierarchy](../../prior-art/ScopedHierarchy.lean) | Typed local behavior, actual fixed wire and first-exit checking; checked recursive receipt/ownership; hierarchical wire elaboration remains open. |
| Ideal universality | [One Marble, Two Proofs](../shared-toggle/universality/README.md), [DirectObservable](../../prior-art/DirectObservable.lean), [UMCObservable](../../prior-art/UMCObservable.lean) | Ideal direct compiler and fixed interpreter with extensible memory; not a physically finite universal machine. |
| VTech-Net | [OneBarrel](../shared-toggle/universality/OneBarrel.lean), [OneBarrelNetwork](../shared-toggle/universality/OneBarrelNetwork.lean), [OneBarrelBatch](../shared-toggle/universality/OneBarrelBatch.lean), [Passage](../shared-toggle/universality/Passage.lean), [one-barrel proof index](../shared-toggle/one-barrel/README.md) | Conditional all-order operational refinement for ideal part laws. Adapter to new receipt model, actual stock part qualification open. |
| Restricted minimum / arithmetic | [Phase proofs](../shared-toggle/one-barrel/README.md), [DECJZ](../shared-toggle/one-barrel/DECJZ.md), [feedback cost](../shared-toggle/one-barrel/DECJZ-COUNT.md) | Restricted component-count lower bound and separate direct DECJZ; combined shared writable register still open. |
| VTech-Geom | [stock evidence](../shared-toggle/STOCK.md), [layout proof](https://github.com/pauloabelha/umc/tree/65475cf500e14c57034f4ea200ef85757c41625a/research/vtech/layout-proof), [compact routing](https://github.com/pauloabelha/umc/blob/65475cf500e14c57034f4ea200ef85757c41625a/research/vtech/lab/COMPACT-LANES.md) | Discrete centreline proofs, custom collision simulations; stock M-56 far handoff/M-18 reset failed. No fitted game. |
| UMC-View | [Workshop](https://github.com/pauloabelha/umc/blob/65475cf500e14c57034f4ea200ef85757c41625a/research/vtech/lab/WORKSHOP-REFINEMENT.md) · [preview](https://umc-36c6tmsi0-pauloabelhas-projects.vercel.app/) | 16 tabs, native modeled top geometry, compiled game and conditional plan, explicit blocked VTech view. |

[Phase 1 proof scope and replay](../../prior-art/PHASE1-RECEIPTS.md) ·
[Lean build receipt](../../prior-art/phase1-receipt-build.txt) ·
[Existing prior-art proof library](../../prior-art/README.md).

## Separate abstract research papers

Keep these manuscripts independent of the Marble Rush submission. The
canonical snapshot is main [2f4d19b9](https://github.com/pauloabelha/umc/tree/2f4d19b9d8f7de0ae236949ccd9462225a02a00f),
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

1. Typed hierarchical connections → flat graph elaboration and receipt
   soundness; actual adapter to the existing one-barrel network semantics.
2. Verified small shared writable register and arithmetic; use the same
   labeled components and traces in UMC-View. The physical room must pass
   all material-routing and reset tests before being called stock.
3. Small 8-bit vertical slice with exact local traces and checkpoint
   refinement. Tic-tac-toe is the first full application acceptance case:
   source, ISA, hardware, actual VTech parts/paths, UI, pause and replay.
4. Efficient RAM and 32-bit ISA only following executable benchmarks and
   proofs; capacity/precision/resource accounting stays explicit.
5. Numerical kernels → small transformer → GPT-2 inference against a
   pinned reference. Quantization is a separately specified model with
   measurable error, not an invisible optimization. Native fast execution
   may summarize only verified macro-steps; no fabricated physical traffic.
6. Parallelism, if useful, after the single-core proof and resource model.
   Barriers and ownership transfers themselves require safety and progress.

The [constitution](../../CONSTITUTION.md) governs every gate.
