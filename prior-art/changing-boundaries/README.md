# What Can a Reset Machine Compute?

[Paper](BOUNDARIES.pdf) · [Source](BOUNDARIES.tex) · [Prior art](PRIOR-ART.md) · [Finite strips and optimization](SUCCINCT.md) · [Device and traces](device/README.md) · [Lean build receipt](../verification.log)

A call from A rolls back through A and resets if allowed to continue. Catching the marble and relaunching at B preserves the computation in progress. A one-bit controller can do this autonomously. The first return to the wrong entrance signals a halt.

| Claim | Where to check it |
|---|---|
| Passive first hits compose, one entrance is safe | [BoundaryCuts](../BoundaryCuts.lean) |
| Exactly the listed finite policy obstructions, both directions | [BoundaryPolicy](../BoundaryPolicy.lean) |
| Two visits, exact masks and shortest witness | [BoundaryAlternator](../BoundaryAlternator.lean) |
| Binary machine diagonal, fixed UMC line source | [BoundaryUndecidable](../BoundaryUndecidable.lean), [BoundaryFixedLine](../BoundaryFixedLine.lean) |
| Reverse volume and weighted antichain | [BoundaryCapacity](../BoundaryCapacity.lean) |
| Unique predecessor forces a cross, binary subdivision preserves histories | [BoundaryInjective](../BoundaryInjective.lean), [BoundaryMerge](../BoundaryMerge.lean) |
| Two local arms, path costs, tape decoding and operational histories | [BoundaryLocal](../BoundaryLocal.lean), [BoundaryLocalBridge](../BoundaryLocalBridge.lean) |
| Finite tables implemented by UMC S/L visits | [BoundarySwitch](../BoundarySwitch.lean) |

## Reproduce

Use Lean 4.24.0 and Lake, Python 3.10 or newer, and a TeX Live installation including pdfLaTeX, Latin Modern, amsthm, booktabs and TikZ. From this directory run

```sh
(cd .. && python3 verify_integrity.py)
./check.sh
sha256sum -c SHA256SUMS
./build.sh
```

The checksums cover the archived edition. A different TeX installation can produce different PDF bytes. The integrated verifier checks the Lean sources and cleans the build. The device checks read the existing compiled libraries, evaluate a Lean row exporter and compare the two switch networks to their archived traces. The PDF proof map lists declaration names and assumptions.

## Scope

- The halt test is conditional on the observation convention. Self-returns and idles have the same label. The observer may restart at either inlet and sees no clock.
- The inactive reset is a single abstract row. In the local construction it is a sweep of finite, potentially unbounded length. The two-visit bound never counts raw switch visits on the strip.
- The unguarded machine needs protection at B for an immediate halt or A after one successful instruction. Either singleton works after at least two instructions. The fixed signed line has two guaranteed steps.
- The formal results cover the operational semantics, local machine, diagonal and compiler lemmas. The hierarchy and polynomial-space classifications use paper arguments. The packed wiring has executable correspondence checks. The integer routing certificate assumes ideal elements and powered transport. Mechanical qualification and a thermodynamic model remain open.

[Earlier FUN paper](../fun-label-cut-edition/FUN.pdf) · [Student paper](../student-label-cut-edition/STUDENT.pdf) · [Short-call classification](../short-call-edition/SHORT-CALLS.pdf)
