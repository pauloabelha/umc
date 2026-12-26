# Isolation from the rocker is not readiness of the component

We can now say something stronger than “the ball center has crossed an
exit plane”, without pretending that this certifies next-ball readiness.

The nominal hinge is at x=90 mm. The board's farthest corner in its
rotation plane has radius sqrt(45²+2²) mm; the divider's farthest corner
has radius sqrt(2²+25²) mm (its center is 12.5 mm above the hinge).
Both are less than 46 mm. A rigid rotation about the fixed z hinge
therefore keeps the whole material rocker in the x slab [44,136] mm,
even if the hinge angle varies. This is a conservative envelope from
the source boxes, not an estimate of an actual molded part.

For a radius-11-mm marble with center x ≤0 at the left outlet, the
ball's entire x interval ends at most at x=11 mm. For x ≥180 at the
right outlet, it begins at least at x=169 mm. Both have a **33 mm full
sphere-to-rocker slab gap**. This is only rocker separation, not
full fixture clearance. Further downstream tracks, a helper, a return
path or another ball can still interfere with readiness or supply work.
No geometry or dynamics have been changed.

## Replay of the old readiness experiment

Original t-gate source SHA-256 exactly matches the now-pinned source.
The independent verifier treats recorded decimal samples as exact
rationals; it tests the entire sphere against the swept slab.

- Across all 100 previous first exits and 2,100 archived samples,
  the minimum full sphere-to-rocker slab gap was 33.0010055 mm.
- All 100 trajectories' sampled x positions were monotone outward.
  This does **not** prove intersample or infinite-time monotonicity.
- All first exits and all 2,100 recorded poses satisfied the correct
  side and candidate nominal retention entry bounds; largest first-exit
  angular speed was 0.010101 rad/s. This does not derive the passive
  energy ledger or future positive work bound.
- Zero first exits met the complete original readiness predicate
  (the radius had not yet cleared the outlet plane). Keep the observed
  17.7–24.0 ms model delay distinct.

An analytic outward-half-space invariant for the actual transport
would be enough to turn instantaneous separation into persistent
isolation from the rocker. It has not been proved here. The first-exit
condition alone is insufficient: the ball could return. A falling
ball trajectory in the bench model is not a valid completed circuit
handoff. Do not infer safe re-entry or a clock period from the observed
separation.

Isolation.lean checks both exact slab conditions and their joint
conditional history theorem. The continuous geometric projection
argument (rotation preserves plane radius) is given in prose, not
mechanized continuous geometry. No new trial, stock fit, clearance of
the rest of the component, validated contact model or full readiness
claim. Seven named theorems, standalone standard Lean axioms.

    python verify.py > /tmp/isolation-summary.json
    cmp summary.json /tmp/isolation-summary.json
    lean -DwarningAsError=true Isolation.lean
    sha256sum -c SHA256SUMS
