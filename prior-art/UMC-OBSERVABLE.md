# UMC as a third native instantiation of the common proof

The authority for this adaptation is the existing checked UMC graph in
`research/shared-toggle/{minsky-cell-lean,fixed-neighbor,signed-prefix,universality}`,
not a new table that imitates the source. The two native universality
routes have different source and component granularities; this note
keeps both visible.

## Checked results

| Native result | New bridge |
| --- | --- |
| `FixedNeighbor.step` and `SignedReplay.Steps` | `raw_run_iff` equates every native trace to the same-length Common.run trace. |
| Native `Within` proofs of 28 local fixed-cell transactions (native `unbounded_transaction`, `signed_source_step`) | `within_first_exit` proves the first outward cell boundary occurs at the stated exit, with no earlier ready observation. |
| Fixed line graph, all integer addresses, fixed Minsky table | `UniversalLine.refinement`: full Observable.Refinement with bound 1500 native primitive switch visits per source transaction; `exact_observation` from the shared theorem. |
| Native finite signed board | `FiniteLine.refinement`: the same schema for every actual finite signed interval, including both overflow outcomes; `distinct_sinks` proves terminal labels remain different independently of tape contents. |
| Native halt/readout equivalence | `UniversalLine.native_observation` identifies the schema's target result with native UnboundedResult. `table_observation` aligns the source side to the native table's result. |
| Native general-purpose compiler `Seven.universal` | `UniversalLine.arbitrary_program`: arbitrary ordinary binary source program + finite input, correct answer on exactly the same fixed native graph, with the existing decoder. |
| Native `AllLarger`, `BoardResult.extend` | `UniversalLine.memory_extension`: observed halt and output iff sufficient finite board exists and every sufficiently large board returns it. This is the native successful-readout extension statement, not a primitive-level embedding claim. |
| Common `MemoryFamily` | `RadiusFamily.family` and `every_finite_prefix`: each finite unbounded source run can execute on every sufficiently large symmetric signed interval, by the common finite-prefix proof rather than a UMC-specific replay induction. |
| Common `Widening` | `RadiusFamily.widening` and `literal_extension`: every surviving native primitive trace extends with **the identical number of primitive transitions**. The proof checks the actual signed wire function's interior, left/right, halt and invalid exits, the retained-bank replacement, and the boundary sensor. Newly installed banks are blank; `embed_initialized` identifies an embedded input with fresh wider initialization when the original input's nonblank support was contained in the narrower interval. |
| Canonical UniversalityDB adapter | `UniversalLine.exportSimulation` and `FiniteLine.exportSimulation` export actual checked upstream Simulation objects; exact canonical endpoint equality holds. Richer typed terminal output/capacity distinctions are still supplied by Observable, not upstream halting semantics. |
| Native binary direct-compiler `Direct.universal` | `DirectCompiler.universal_run`: the same source halt/result theorem over Common.run instead of native Steps, with actual terminal head/state and independently decoded observed tape. |
| Same unary-erasure program as the native Bickford and Pitt examples | `DirectCompiler.unary_trace`, `unary_run`: exact 405 native direct-compiler primitive switch visits on the original Direct.board; 60+60+45+100+140, respectively. Three instantiated squares use 3(20·3+1)=183 native primitive switches excluding transport, lifts and wire resources. |

The fixed-line observation is deliberately not a hidden high-level
interpreter. Its additional Boolean is a read-only observation:
did the latest primitive step cross a cell boundary or exit at a
terminal? `erase_step`, `erase_run` and `lift_run` prove the exact
projection and lift of real primitive paths; no transition depends on
the annotation. A native Within path stays inside a specified physical
cell before its exit. The adaptation makes that verified fact usable
by the same FirstExit interface as the Bickford and Pitt traces.
A ready checkpoint cannot be inserted by the observer during the cell
traversal. Terminals always read out their actual native label and
the two observed bits per native bank, not a copied reference tape.
The finite source's readout is independently defined as clipping the
source tape to the finite interval, then equated to the native target's
readTape through `read_clip`.

## Two-sided memory vs one-sided widths

Bickford/Pitt use finite one-sided natural-address tapes in the
shared development; the fixed UMC graph uses signed integer addresses.
Radius r selects the native board [-r,r], so width is 2r+1. The constant
base radius in `need` covers the supplied finite inscription; the
dynamic requirement is its maximum with the head's absolute address.
The embedding preserves old integer coordinates, not rectangular
rescaling or relocation of the input.

The generic RadiusFamily theorem preserves the cropped relation for
arbitrary source tape functions. A full finite inscription includes
the independent obligation that all nonblank input lies inside its
base radius. For exact full output on the whole unbounded tape the
native finite-support, readout, and uniform-extension theorems remain
authoritative, and are explicitly reexported through
`UniversalLine.memory_extension`. The separate primitive embedding
does not preserve a capacity-overflow transition: in a larger board
its successor may instead be an ordinary inlet. This is precisely why
the common Widening law is scoped to surviving steps.

## Honest scope and costs

The complete Observable instance of this file is for UMC's native
fixed universal seven-state four-symbol line, not the distinct
direct binary compiler. The fixed-line cell cost is bounded by
1500 primitive switch visits per Minsky table instruction; source
binary instructions on that universal interpreter can involve many
such transactions, and their cost is not the direct compiler's cost.
The checked direct proof and unary example run the actual direct
graph and contain no added reference-driven transition. Its existing
multi-bank dispatch theorem specifies exact endpoints and visit count;
this bridge does **not** claim an additional full Direct Observable
instance from that endpoint alone. Doing so requires a separate proof
of absence of any earlier observable ready checkpoint during the
multi-bank transaction.

The direct example starts over address 1 with a single 1 at address 1.
It executes the same four moves and final halt as the Bickford/Pitt
concrete example and returns three blanks with absolute head 1 and
state 2. Its 405 native switch visits are not Bickford double-switch
crossings, Bickford wire/board phase events, or Pitt query/compute
releases: those units are not interchangeable. The 183 switch-site
footprint excludes transport and support, and the verified physical
universality claim is still open. None of the mechanical, energy or
geometric realization obligations has been weakened.

## Build and audit

Lean 4.24.0, warnings treated as errors; native dependencies rebuilt
from the unchanged source files in an isolated copy. The original
native Lake project builds `Direct Full Footprint` and its transitive
dependencies (70 native jobs). For independent reproduction from repo
root with an installed Lean 4.24.0:

```sh
set -eu
repo=$PWD
scratch=$(mktemp -d)
cp -r research/shared-toggle/{minsky-cell-lean,fixed-neighbor,signed-prefix,universality} "$scratch/"
(cd "$scratch/universality" && lake build Direct Full Footprint)
# Existing shared module library (including MemoryFamily) first:
(cd prior-art && lake build Observable MemoryFamily Interop)
LEAN_PATH="$repo/prior-art/.lake/build/lib/lean:$scratch/universality/.lake/build/lib/lean" \
  lean -DwarningAsError=true prior-art/UMCObservable.lean
```

For a single integrated project instead, add the native sibling library
declarations from the existing universality Lake project to the shared
prior-art Lakefile, adjusting the srcDir values to
../research/shared-toggle/minsky-cell-lean, ../research/shared-toggle/fixed-neighbor,
../research/shared-toggle/signed-prefix and ../research/shared-toggle/universality
respectively, and register UMCObservable in the shared roots. The
independent test used unchanged original native code; no shared Lakefile
or native proof source was modified in this track. Assert all reported
axiom dependencies belong to Lean's ordinary axioms; no sorryAx,
assumption of universality, or native-decision axiom is permitted.
