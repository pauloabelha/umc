# Cairns grid probe

[One-page verdict](Verdict.pdf) · [LaTeX](Verdict.tex) · [Probe](probe.py) · [Lean source](Pop.lean) · [Review queue](TODO_VERIFY.md)

**Neither approach resolves the unrestricted problem.** We use global halting throughout. The primary text is [Cairns, arXiv:1508.00161v2, §2.5, pp. 11–12](https://arxiv.org/pdf/1508.00161#page=12). Its unary conjecture does not impose recurrence, and its sentence does not specify the local/global distinction. The [2018 journal edition](https://doi.org/10.1137/16M1091964) wording is **UNVERIFIED** here. The notes make no priority claim. All statements outside the Lean boundary below are paper arguments, finite computations or explicit source comparisons.

## Results to audit

| File | Claim | Restriction |
|---|---|---|
| [drift.md](drift.md) | **Main candidate.** Global halting is decidable for passive prefixes at subcriticality or critical nonzero drift. | Nearest-neighbour square grid, irreducible positive-mean quotient, cycle displacements spanning the plane. The phase-removal argument can loop at zero drift. |
| [gradient.md](gradient.md) | Two gradient bounds and two absolute noncritical bounds. The proposed transverse order has an explicit antichain. | Critical comparison assumes periodic increments from zero and positive paths on the lift. |
| [crossing.md](crossing.md) | Finite signed intersection formula on the period cell. | Application to grid walks requires the balance and disjointness hypotheses. |
| [packets.md](packets.md) | Independent decision by waves for subcritical weighted packet grids and two extensions. | Requires incoming capacity or the stated variant. Uses two geometric lemmas from Lupercio. |
| [activation.md](activation.md) | A single preload turns a zero output into the identity with forced leakage. A divider's phase can be set locally. | The four-row construction uses transients and quadratic work. |
| [feedback.md](feedback.md) | A large first deficit forces nearby traffic. The all-wire reduction has a computable first-witness cutoff under the stated hypotheses. | Assumes total open launches. The all-wire result needs bounded self-loss plus recurrence or a supplied linear work bound. A small isolated deficit does not certify an all-wire halt. |

The main proof and the packet proof have different domains. For instance a loaded phase can violate prefix passivity while obeying incoming capacity. No argument classifies the entire supercritical regime.

## Reproduce

From this directory, with standard Python 3.11, Lean 4.24.0 and Tectonic with Latin Modern, run

```sh
python3 -B probe.py
python3 verify.py
./build.sh
```

For a populated Tectonic cache use `./build.sh --only-cached`. No network is needed for the Python or Lean checks. Receipts are [finite checks](logs/probe.log), [kernel build](logs/lean.log) and [PDF build](logs/latex.log).

The probe directly simulates a grid without a finite boundary. An event limit raises an error. The 1,282 phase tests use 625 four-site inputs and 16 concentrated inputs for each of a recurrent and a transient law. They compare two schedules and replay two rounds of phase subtraction with exceptional copies frozen. Additional checks cover positive-drift escape, a zero-drift phase loop, different outcomes with identical means, a second wave, 64 cut shapes, 96 critical gradients, four divider periods, the four-row gated response for inputs zero through 96 and the [crossing identity](crossing.md) on 357,040 ordered pairs of closed walks. Infinite behavior is inferred only from the stated induction or invariant. This is not an implementation of the full decision procedure.

## Lean boundary and next target

The checker builds `Pop.lean` in an empty directory with trust level zero and warnings as errors. It verifies exactly twelve dependency reports, allowing only `propext`, `Classical.choice` and `Quot.sound`.

* `GridPop.active_covers` proves the overlap argument from minimality among lossless budgets. `prod_mono` and `transport` treat incoming lists and the shifted unary emission laws.
* `least_after_pop` transfers a least budget through a supplied fixed production vector under the stated phase condition. `surviving_site` rules out deleting a whole active circulation without a surviving site.
* `warp_contraction`, `warp_bounds`, `warp_eq` and `strip_bound` bound projected displacement along an integer path whose steps start in a specified finite family of bands. The hypotheses include this cover.
* `GridPop.Integral.move`, `GridPop.Integral.sum` and `GridPop.crossing` prove the signed crossing argument in a finite cell satisfying explicit shift and generation laws. The first current is balanced. The second is an additive integral annihilating gradients. Zero pairing at the starting translate implies zero determinant.

**Next formalization target.** Construct these currents from the projected closed walks in distinct terminal classes, verify the cell and integral laws, and derive zero initial pairing from disjointness. Then construct the exceptional-band cover and feed it to `strip_bound`. Weighted conservation, effective enumeration, phase termination, path extraction and the final finite-window algorithm are also paper proofs. Neither the full theorem nor the feedback obstruction is Lean-certified.

## Source boundaries

The packet argument uses [Lupercio v1](https://arxiv.cnoctave.top/pdf/2612.09288#page=14), Lemmas 4.1 and 4.4, and adapts Proposition 4.5. The weighted extension is our argument. The preprint distinguishes finite total work from vertex prediction on printed pp. 3 and 53. The three earlier papers remain unchanged. See [their research index](../README.md).
