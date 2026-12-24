# How Much Can Two Visits Compute?

[Paper](SHORT-CALLS.pdf) · [Source](SHORT-CALLS.tex) · [Literature](../label-cut/PRIOR-ART.md) · [Replays](../protection-experiments/README.md)

A separate research paper on fixed-start entrance protection when the input consists of local tables, public names, wires and initial states. The parameter h counts visits per original call, guaranteed from every store. All completed calls reach a single terminal. Each chosen protection keeps the corresponding entrance callable.

| States per site | Visits | Fixed-start result |
|---|---|---|
| 2 | 2 | Forced labels plus exact bipartite vertex cover, with converse |
| 2 | 3 | PSPACE-complete, including the empty mask |
| 3 | 2 | PSPACE-complete, including the empty mask |

The [companion paper](../fun-label-cut-edition/FUN.pdf) treats explicit global tables. This paper restates the interface and proves its own classification. The two papers share the definition and the ordinary-quotient bridge. The hardness results here concern ideal finite roles with program-specific wiring. They count neither construction cost nor mechanical reliability.

## Proofs

- [LocalObservation](../LocalObservation.lean) identifies the first possible failure. [LocalUniform](../LocalUniform.lean) proves the uniform cross-target criterion without a visit bound.
- [LocalBinary](../LocalBinary.lean), [LocalBinaryBridge](../LocalBinaryBridge.lean) and [BipartiteRealization](../BipartiteRealization.lean) give the marker closure, bipartition, literal quotient equivalence and converse. [LocalMatching](../LocalMatching.lean) gives a lower bound for any matching and certifies optimality when given an equal-size cover.
- [LocalSource](../LocalSource.lean) defines deterministic read/set reachability and the simulation criterion. [LocalRoute](../LocalRoute.lean) connects bounded routes to networks. [LocalThreeVisits](../LocalThreeVisits.lean) and [LocalThreeStates](../LocalThreeStates.lean) prove the two reductions through actual quotient agreement. Their source is Theorem 2.6 of [Ani et al.](https://erikdemaine.org/papers/GadgetsIO_TCS/paper.pdf).
- The paper supplies the complexity theory, construction of a maximum matching and associated cover, uniform running time, port relabelling and linear site counts. Executable tests cover both simulation schedules and the binary algorithm.

## Build

Use a full TeX Live installation including TikZ and the LIPIcs dependencies. Run `./build.sh` in this directory. It runs three pdfLaTeX passes using the official resources at `../fun-edition/template`. Check the distributed files with `sha256sum -c SHA256SUMS` before rebuilding. From the parent directory run `python3 verify_integrity.py` and `python3 protection-experiments/run.py`.
