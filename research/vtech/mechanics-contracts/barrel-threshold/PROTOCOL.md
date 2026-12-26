# Mass-threshold rendezvous preflight

The documented VTech Tip & Swirl experiment uses accumulation of mass to
tip the Green Flip & Tilt Barrel. Stock threshold, discharge, repeat
ability, materials, capture and dynamic response are not measured.
A k-participant abstract replacement must not count mere arrivals as
distinct participants. The following bounded experiment tests a
conditional unequal-mass threshold, rather than tuning a physics
simulation to a desired result.

Freeze the model: one control role C, one writer role H, n additional
padding roles; each token is admitted at most once per meeting. The
state is (C-present, H-present, pad count); all three categories have
closed nonnegative integer mass intervals in a shared unit. The threshold
is an interval [Tlo, Thi], and tipping is modeled iff loaded mass ≥ T.
Padding intervals apply to each token separately; no measured values
are supplied. Under a full-load lower bound ≥ Thi and all three strict
maximal proper-load upper bounds < Tlo, prove tipping iff all intended
participants are present for any admissible load and threshold.
Check the converse failure witnesses for omitted bounds. Separately
prove the projection to a two-role arrival/release trace stutters on pads;
the extra tokens must still arrive, discharge, and be returned by real
routes; no proof of physical liveness from a safety guard alone.

Enumerate n=0..3, role and pad mass interval endpoints 1..4,
threshold interval endpoints 1..16, all admissible presence states
and extremal loads. Compare the analytic conditions with the exact
exhaustive criterion. Include unequal mass early-trip negative case,
a threshold too high, and duplicate-arrival counterexample. Accept only
zero disagreements; no stock claim. No actual physics execution.
