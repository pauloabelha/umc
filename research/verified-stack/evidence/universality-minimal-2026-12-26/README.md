# Independent universality core: audit and refactor

Base: `9b935ae518567356553f3c0330639624b4974ab5`, Lean 4.24.0.
Read [the minimal semantic audit](../../../shared-toggle/universality/MINIMAL-AUDIT.md)
first; the source is the authority.

## What changed

Generic primitive paths no longer import Minsky replay. Ordinary binary
machine semantics no longer import the tag encoding. Generic scheduled
refinement no longer imports the fixed interpreter. The concrete direct
barrel theorem and the fixed-barrel theorem are separate entry points;
the old OneBarrelNetwork module remains a compatibility import. Direct
raw terminal equivalence and progress were proved without a hypothetical
device or a decoder premise. The 72 checked original declaration
signatures and bodies were preserved, ignoring whitespace/comments.
The historical manuscript and its figures are unchanged.

## Reproduction and results

- `verify_minimal.py` [source](../../../shared-toggle/universality/verify_minimal.py),
  [fresh transcript](isolated.log): 16 isolated modules, 14 required
  declarations, only propext/Quot.sound and no unchecked proof.
- Full historical and refactored universality rebuild
  [transcript](full-universality.log): 271 axiom reports, 259 required
  declarations, all 28 fixed-machine row certificates and five direct
  marker replays checked. The optional five longer Python examples were
  not requested or run.
- Compiled [dependency audit](dependencies.log): actual direct theorem
  type and proof reach the explicit flag, primitive wiring, and barrel
  transitions; no fixed graph or oracle enters the direct proof.
- [Preservation check](verify-moves.py), [result](source-preservation.log):
  72 unchanged critical declarations; source baseline checked against
  13 exact remote blobs. A full-history checkout can run the script
  directly; the build used a shallow checkout with identical old blobs.
- [BarrelMutation.lean](BarrelMutation.lean), [kernel output](barrel-mutation.log):
  an outlet-correct but write-wrong mutation and a sharp 14-contact
  witness. Both proofs are axiom-free.
- [FixedWitness.lean](FixedWitness.lean), [kernel output](fixed-witness.log):
  a concrete fixed-interpreter write and actual raw halt for all
  admitted schedules, using the proved concrete device.
- [Lock reconciliation](lock-reconciliation.json): 440 unchanged,
  16 explicitly revised, 7 added; no locked source removed.

The first integrated incremental build hit a process exit 137 at
ResourceComparison, already known to be resource-intensive.
[Failure receipt](integration-first-failure.txt). Rebuilt that target
alone [successfully](resource-retry.log), without changing proof sources.
The subsequent integration receipt is recorded separately.

No claim of a minimal physical gadget or stock-part qualification follows.
No new CPU features, simulator changes, manuscript rewrites or physical
experiments are included.

## Integrated verification completed

The retry [passed](integrated-build.log): 357 build jobs, 463 locked
files, 8,062 public PriorArt/MarbleCore theorem declarations audited,
210 required dependency checks; only standard Lean axioms, no sorryAx.
The isolated direct and full universality builds were fresh; the
repository-wide audit was incremental after rebuilding the affected
dependency chain. No physical qualification claim.

[StatementDependencies.lean](StatementDependencies.lean) and
[its exact report](statement-dependencies.log) enumerate the actual
project-defined constants reachable from theorem *types*, including
compiler-generated instances and structural helper definitions:
direct raw terminal theorem 56 definitions and 6 inductives;
concrete barrel raw terminal theorem 102 definitions and 12 inductives;
fixed ideal interpreter 516 definitions and 15 inductives;
fixed barrel interpreter 559 definitions and 21 inductives.
These counts do not mean every implementation declaration is a separate
semantic assumption. Standard-library constants are reported separately.

Run diagnostics after the integrated build from `prior-art`:
```sh
lake env lean ../research/verified-stack/evidence/universality-minimal-2026-12-26/BarrelMutation.lean
lake env lean ../research/verified-stack/evidence/universality-minimal-2026-12-26/FixedWitness.lean
lake env lean ../research/verified-stack/evidence/universality-minimal-2026-12-26/StatementDependencies.lean
```
