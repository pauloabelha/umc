# The joint's longitudinal momentum budget

The 20 connected nominal trials were repeated with only additional
read-only normal and tangent impulse observations from the solver.
All 37,692 state samples and original aggregate contact fields,
outlet and pose observations matched exactly. The archived extra
receipt contains just the 2,441 ticks from after the early corridor
sample through the later bare-fixture guard; the original state
sequence remains in ../seam-receipt.json.gz. 1,452 steps had positive
impulses from multiple bodies. The fixed floor, cheek and receiver
seam cannot honestly be treated as the single-floor rolling segment
used after the later guard.

For the outward longitudinal direction, momentum p=m v. Over the
contact window, gravity is vertical, so if the solver's stored normal
impulse Jn and two tangent components Jt1,Jt2 completely account for
contact impulses in an orthonormal basis, then the absolute
longitudinal impulse is bounded by

    |nx| |Jn| + |Jt1| + |Jt2|.

Sum the bound across actual simultaneous contacts and along the
trajectory. If a separately validated residual/error budget is
included, total adverse impulse less than initial outward momentum
implies strictly positive momentum at every prefix. Five new Lean
theorems check this conditional budget and the necessity of accounting
for the residual. No exact ratio or trajectory needs to be forced,
provided the certified budget is complete.

The recorded stored-impulse sum for every one of the 20 runs was
between 7.732% and 14.759% of initial momentum. That attractive margin
does NOT prove that the stored impulses represent all actual impulse.
The independent decimal replay detects **582 of 2,441** steps where
the observed absolute longitudinal momentum change exceeds the
stored bound, maximum excess 8.861e-6 N s. Although the measured
longitudinal momentum at every sample is above the resulting
cumulative lower bound, this is not a validated error law.
An ex-post sensitivity check charging each step the largest observed
residual in that same run consumes at most 34.579% of initial
momentum in all 20 runs. This is data-dependent, not a prospective
or certified uniform bound. It is useful only for choosing the next
measurement and robust-model target, not a physical theorem.

The resulting research problem is a single strict inequality on
validated contact and residual budgets over a specified seam
admission envelope, together with progress to the later floor-only
guard and rocker isolation. A high-margin estimate on these nominal
samples is evidence for studying that contract; it cannot replace
existence/progress, stock geometry, tolerances or experimental
model validation. No repeatable physical loop or stock kit
universality has been established.

## Reproduction

Use the same pinned source copy and read-only observer setup as
../README.md. Apply instrument_axial.py after the earlier observers,
copy seam-axial.mjs into that copy and run it. This produces axial-full.json
temporarily. Run python extract.py PATH/axial-full.json to check every
original sample against the prior receipt and store only new seam
observations. Then run python verify.py to reconstruct summary.json.
Lean 4.24.0: lean -DwarningAsError=true MomentumBudget.lean.
