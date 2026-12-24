# Computational Power under Changes of Boundary

[Paper (PDF)](SPECTRUM.pdf) · [Source](SPECTRUM.tex) · [Prior-art comparison](PRIOR-ART.md) · [Lean](../BoundarySpectrum.lean) · [Build receipt](../verification.log)

## Main result

For a finite public alphabet P with at least two members, let U be the set of permitted intermediate endpoints. All launch labels remain available. Consider effective deterministic tables that restore the full input-dependent initial store at the same exit after at most two abstract visits. The safety spectrum of such a table is an antitone family of input languages indexed by U.

Exactly the following families are realizable:

1. The empty exposure is safe on every input.
2. Greater exposure can only shrink the safe language.
3. Each safe language is co-recursively enumerable.
4. The safe language of every singleton exposure is decidable.

The construction has exactly the public label type P. It has no auxiliary always-exposed labels. It selects a controller pair dynamically by two self-returns. A finite-support enumeration drives the scan, and a separator permits repeated names when verifying that support. A stored last-return name forbids a second uninterrupted return through that name. The per-input initial store is restored on every completed call, regardless of the phase.

## Verification

The source uses Lean 4.24.0 and the existing ResetTable and OperationalQuotient semantics.

| Declaration in PriorArt.BoundarySpectrum | Statement |
|---|---|
| returns_reset, bounded_visits | Every return immediately resets if continued, and every call completes within two visits |
| safety_iff | Exact characterization by failing singleton tests and listed pair obstructions |
| representation | Sufficiency against the existing literal wrapped quotient |
| singleton_test | Necessity of decidable singleton languages, with an executable Boolean test |
| enumerated_basis | Extract finite supports from any table by enumerating launch trials |
| extract, construct_correct, exact_representation, family | Both directions, using total atom tests and finite-support enumerators |
| selfReturn_square | Square-zero self-return maps in every such table |
| a_square, b_square, ab_iterate | Factorization and exact iteration of any partial function on a two-phase extension |

Lean checks the semantic equivalence and constructive algorithm at the level of total functions supplied as data. Computability of those data, translation of the four conditions into effective enumeration, and the complexity-class corollary are paper arguments. No computability property follows from a Lean function type alone. The extension to arbitrary terminating call lengths with bounded changes is also a paper argument.

From prior-art with Lean 4.24.0 installed:

```sh
python3 verify_integrity.py
python3 boundary-spectrum/replay.py
```

The clean integrated verification checks 202 locked files, 169 build jobs, 3,739 theorem declarations and 127 dependency obligations, all with standard axioms only. The independent finite replay exhausts the 5, 19 and 167 admissible upward-closed failure families on 2, 3 and 4 labels respectively, and compares 2,844 policy outcomes. Each support name is repeated intentionally. See [results.txt](results.txt). The finite scanner saturates at a final empty enumeration stage, which preserves histories up to the first cross.

For reproduction of the archived PDF, use a TeX Live installation with pdfLaTeX, Latin Modern, amsthm, booktabs and hyperref. From this directory run `sha256sum -c SHA256SUMS` and then `./build.sh`. The archived PDF hash concerns this edition; another TeX installation may produce different bytes.

## Scope

The abstract two-visit bound counts the evaluation of one total row as one visit. Intrinsic latency, reversible state accounting and a nearest-neighbor implementation of the whole spectrum construction are future resource questions. [The earlier boundary paper](../changing-boundaries/BOUNDARIES.pdf) proves reset capacity, the predecessor threshold and the local halt reduction. The new theorem is independent of that substrate.
