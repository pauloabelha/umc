# UMC-IR: scoped traversal receipt, initial checked slice

24 December 2026. Target architecture: MarbleC (source compiler), Marbly
(ISA), MarbleCore (verified macro/blueprint blocks), UMC-IR (ideal shared
switch hardware IR), VTech-Net (conditional asynchronous implementation),
VTech-Geom (physical placement/routing), and UMC-View (read-only projection).
This first slice extends the existing executable finite table model in
`Certificate.lean`; it is not a second independent ideal executor.

## What Lean checks

- `eventStep_project` projects an explicit primitive event to the existing
  `Certificate.advance`. The event includes exact site, inlet, old bit,
  chosen outlet, new bit, and next destination. The checker recomputes
  each from the table and wire, never trusts a submitted write or next port.
- `expand_exact` equates checking a chronological binary receipt tree and
  replaying the expanded event list, even when feedback revisits a leaf.
- `first_sound` connects accepted positive global first-exit receipts to
  the existing `Common.FirstExit` theorem.
- `scoped_first` proves a first exit of an internal leaf set. Every prefix
  before completion is inside; the endpoint is outside. Interior blocking,
  early exit and illicit reentry within the same receipt fail.
- `valid_ownership` proves that a finite binary containment tree covers
  every site once and only once; `path_subset` proves subtree ownership
  inclusion. `nesting` requires every nested call to descend strictly
  relative to its parent call. Repeated visits to one leaf are siblings,
  not duplicate physical instances.
- `checkTree_sound` proves that an accepted nested receipt carries a
  first-exit witness at every declared scope and the same flat event
  execution. `document_sound` adds the global first exit, circuit validity,
  initial state admissibility, and explicit nesting check.

The tree is initially an ownership tree over an explicitly supplied
validated flat circuit, NOT a compiler from hierarchical connection
declarations. That elaboration plus its topology-preservation theorem
remains the next part of Milestone 1. Named scopes don't add executable
state. The finite checker verifies the submitted execution rather than all
possible states of a parameterized component. Universal macro contracts,
asynchronous one-barrel refinement and physical DRC/geometry/contact
qualification remain separate.

## Concrete positive and negative checks

Kernel reduction (`by decide`), no native oracle:
- Feedback trace revisits the first site after visiting the second and
  exits normally, including explicit internal scope first exit.
- Duplicate/missing leaf IDs, wrong scope, nonexistent path, non-descending
  nesting, skipped event, wrong old bit, wrong outlet, wrong next wire,
  continuation after terminal, all rejected.
- Actual shared-switch S/L truth table (sense old bit and toggle; blind
  line toggle); all four two-bit ripple increment words accepted, including
  the overflow exit. Wrong completed state and cut carry reject.

The existing one-barrel refinement theorem should be linked via a typed
adapter between the explicit finite table S/L basis and the existing
`OneBarrelNetwork` ideal wire type. Do not assume the VTech stock-room
contract is mechanically qualified. A canonical Zoom reconstruction must
account for hidden helper-return stages; observable equality is not
literal microscopic state equality.

## Reproduce

Lean 4.24.0 with `warningAsError=true`. The two added modules compile
against the existing prior-art package's `Certificate` and `Common`
(the pinned repository sources); add the roots in `lakefile.toml`.
From the prior-art directory run
`lake build HierarchicalReceipt ScopedHierarchy`, or directly with
`LEAN_PATH=.lake/build/lib/lean` plus the directory containing compiled
`HierarchicalReceipt.olean`. The added modules were separately verified
using the exact local Lean binary and dependency artifacts. No full
repository rebuild is claimed. Only ordinary Lean axioms
`propext` and `Quot.sound` appear in printed results; no sorrys.
