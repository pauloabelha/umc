# Reliability qualification protocol

## Distinguish four kinds of evidence

1. **Proof:** exact semantics and adjacent-layer refinement in Lean.
2. **Implementation:** finite exhaustive checking of small state spaces and
   randomized differential replay on actual artifacts. Use an independent
   spec, systematic interleaving search, reproducible failure traces and
   mutation controls. An unchanged deterministic input rerun 10,000 times
   is not 10,000 independent opportunities to discover a fault.
3. **Physical model:** simulation on a fixed, identified geometry and
   nonsmooth/hybrid mechanical model, with declared model discrepancy.
4. **Hardware:** measured success and failure on identified actual parts.
   Physical qualification cannot be inferred from software replay.

## Freeze the campaign before executing it

For each component then circuit, publish:

- the exact input/output port contract, full retained state, launch/reset
  procedure, readiness region, energy and marble conservation;
- source, assembly, part IDs/revisions, model parameters, units,
  simulator/solver versions, tolerances, numerical convergence procedure;
- the admissible initial states and inlet envelopes (position, velocity,
  spin, orientation, release timing), parameter ranges, and empirical
  justification for any probability distribution;
- the trial count (initial target 10,000 per circuit and declared profile),
  independent seeds, sampling plan, failure classifications, timeouts,
  acceptance threshold and planned confidence analysis;
- a separately identified calibration population and untouched validation
  population. Any redesign creates a new version and campaign.

Automatic success requires the specified first exit, exact final logical
state, preserved untargeted state, no lost/extra marbles, no hidden external
intervention, and valid readiness for subsequent use. A circuit can exit
correctly and still fail because a helper is late or a lever is bouncing.
Record failures, jams, wrong ports, stale states, missing contacts,
non-settling and timeouts. Simulator crashes and invalid experiments
remain separate unresolved outcomes and cannot count as successes.
Preserve consecutive repeated calls with no artificial state repair.

## Qualify the observer before qualifying the part

For the first rocker-and-inlet coupon, identify the part and fixture, use
a fixed camera and scale reference, and annotate the inlet crossing,
contact/state change, first exit and sustained readiness. Photographing
the correct outlet alone cannot establish readiness. Calibrate event
detection independently against manually annotated clips spanning
bounce, occlusion and near-boundary arrivals. Freeze the settling
criterion and timestamp uncertainty before validation. Frame spacing is
not itself calibrated timestamp accuracy.

Let arrival and readiness lie in measured intervals
`[a_min,a_max]` and `[r_min,r_max]`. For a strict positive guard, the
slack interval is `[a_min-r_max,a_max-r_min]`. Its lower endpoint must
be positive to certify timing; when its upper endpoint is negative,
arrival is too early. Otherwise the guard is unresolved. Report
unobservable/marginal trials as indeterminate, not successes; keep them
in the attempted denominator. Calibration data are not scored validation
trials, and simulation settling times are not hardware specifications.

## Three complementary search regimes

- **Exhaustive or systematic:** enumerate finite states, both entrances and
  enabled interleavings; use proven partial-order reductions where valid.
  At L0.5 use interval reachability or conservative hybrid enclosures
  where the bounds and existence assumptions can actually be certified.
- **Adversarial stress:** search near release races, grazing impacts,
  friction transitions, tolerance extremes and composition-envelope
  boundaries; minimize and replay counterexamples. Keep these targeted
  results distinct from estimates of ordinary-use failure frequency.
- **Statistical demonstration:** draw independent realizations from a
  frozen justified joint profile. Preserve correlations among physical
  parameters and report sensitivity to the profile. Randomization
  stratified by specimen/assembly, operator, wear and environment is useful
  but repeated visits to the same specimen are clustered, not automatically
  independent Bernoulli trials. Keep all raw observations and estimate
  uncertainty at the appropriate independent unit.

For rare events, importance sampling or adaptive stress testing can find
failure mechanisms more economically; unweighted fractions from biased
search do not estimate ordinary-use reliability. If estimating a
probability with importance sampling, specify likelihood ratios/support
and report estimator variance.

For independent Bernoulli trials under the stated profile, zero failures
in n trials has the exact one-sided upper confidence limit
`p_U = 1 - alpha^(1/n)`. For n=10,000 and alpha=0.05 this is
approximately 0.00029953 (0.029953%). Use exact binomial intervals when
failures occur. This is per circuit/profile, not a simultaneous claim
across the suite; predeclare multiplicity correction if needed.
Simulation intervals quantify sampling uncertainty conditional on the model,
not uncertainty that the model is faithful to stock hardware.

Do not infer system reliability from multiplying per-contact successes
without defensible dependence assumptions. A union bound can combine
valid conditional per-visit failure bounds; explicit whole-circuit
repeated-use trials remain necessary. Physical measurements must cover
different assemblies, parts and aging regimes. Validate component
handoffs, settling times, source trajectories, and solver resolution
before running expensive large campaigns.

## Methodological references

- Musuvathi et al., *Finding and Reproducing Heisenbugs in Concurrent
  Programs*, OSDI 2008. [Primary paper](https://www.usenix.org/legacy/event/osdi08/tech/full_papers/musuvathi/musuvathi_html/index.html).
- Lee et al., *Adaptive Stress Testing: Finding Likely Failure Events with
  Reinforcement Learning*. [Primary manuscript](https://arxiv.org/abs/1811.02188).
- NIST, [exact binomial confidence limits](https://itl.nist.gov/div898/software/dataplot/refman2/auxillar/exacbici.htm)
  and [reliability testing with a lack of failures](https://itl.nist.gov/div898/handbook/apr/section1/apr132.htm).
- UMC [mechanical bridge plan](../docs/MECHANICAL-BRIDGE-PLAN.md) and
  [existing component evidence](../research/vtech/mechanics-contracts/README.md).
