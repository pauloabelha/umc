# One Wire, Three Marbles

**Major revision.** [Paper](One-Wire-Three-Marbles.pdf) · [LaTeX](One-Wire-Three-Marbles.tex) · [Referee report](audit/Referee.pdf) · [Review and replay notes](audit/README.md) · [Citation checks](TODO_VERIFY.md)

## What the proof assistant checks

[Monitor.lean](lean/Monitor.lean) works on projected contacts at two watched forks. Lean 4.24.0 checks seven declarations in the WatchedForks namespace.

| Declarations | Scope |
|---|---|
| closure, invariant | Closure and reachability in the finite certificate for the projected transition system |
| fair_forces_checkpoints | Every infinite successful path satisfying the projected witness fairness predicate has arbitrarily late checkpoints |
| canonical_reset, arbitrary_calls_reset | One canonical call or a finite list of canonical calls returns to the initial state |
| simultaneous_reset_false | An ordinary call ends at (1,0) with the witness at V, and the stated continuation returns to the initial state |
| fair_path_exists | A concrete infinite fair path exists |

**Theorems A–D and all appendices are paper proofs.** The projection erases most contacts. Physical guards, rejection and fairness transfer, the compiler, decision algorithms, ordinal ranks, exact spacing and entropy are outside the Lean result. The certificate cannot by itself prove the three-marble reduction. The separate transient argument in Appendices A–B assumes a strongly connected infinite mean graph and still needs independent review.

## Changes after review

- Sections 1–4 and Appendix C recompute the critical gradient bound in each reindexed component after effective supply and exceptional rows are known. Fixed input and finite phase changes can yield a downstream difference of at least 2m − 2.
- Sections 8–12 distinguish the finitely branching tree of contacts from the possibly infinitely branching tree of rounds. Each fork resets immediately after its own final red contact. Appendix G assumes one fixed private witness module and the stated two-program interface. It proves no unrestricted hardware lower bound.
- Appendices D–F derive the exact first spacing for the padded family. The shift of finite type uses a fresh reset for each launch at every wired position. Holding the launch fixed can destroy shift invariance. Appendix H supplies the solo decision procedure used for the promise.
- The historical report covers several drafts. Its cross-paper checks are kept separate from the seven declarations above.

## Reproduce

Use Lean 4.24.0, Python 3.11 or later with assertions enabled, and Tectonic with Latin Modern and AMS fonts. Run in this directory.

```sh
./build.sh
(cd lean && python3 verify.py)
python3 audit/replay.py
```

Use `./build.sh --only-cached` with a populated Tectonic bundle. The verifier uses a clean temporary directory, trust level zero, warnings as errors and an allowlist of propext, Classical.choice and Quot.sound. The replay compares seven submitted transcripts and three additional checks. No finite replay certifies an infinite claim.

[TeX log](logs/latex.log) · [Lean log](logs/lean.log) · [Replay log](logs/tests.log)
