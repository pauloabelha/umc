# Receiver seam: a rolling-momentum ledger

In an outward x / vertical y cross-section, let p be the marble's
longitudinal momentum, h its angular momentum about the centre along the
corresponding oriented z axis, and r the radius. A point impulse
(Jx,Jy) at centre-relative offset (x,y) changes p by Jx and h by
x Jy - y Jx. Thus the exact ledger L = r p - h changes by

    dL = (r+y) Jx - x Jy.

At the lowest point (0,-r) every tangential impulse cancels, without
requiring ideal sticking or a particular friction coefficient. At an
edge or cheek it need not cancel. With |x| <= a, |r+y| <= b,
|Jx| <= j, and |Jy| <= k, the absolute change is at most b*j+a*k.
This statement accounts for one point impulse; actual offset bounds,
impulse completeness, non-point torques, external forces and residuals
must be established separately. The earlier impulse readout does not
record the contact offsets or all impulse directions.

For a homogeneous rigid sphere of mass m, I=2mr²/5, u=-r omega_z
and outward speed v, 5L/(mr)=5v+2u. Writing s=v-u gives
5v+2u=7v-2s. If the normalized ledger starts at P0, its cumulative
adverse change is at most C and s >= -S at every checkpoint, then
v >= (P0-C-2S)/7. Strict positivity follows for every checkpoint
if C+2S<P0. This is conditional, not a guarantee of physical
progress. Positive spin alone can keep P positive even with v<0.

The Lean file proves the impulse identity, bottom invariance, rectangle
bound, finite ledger budget and positive-speed consequence. It uses
scaled integers; the physical bridge must establish consistent units,
rounding enclosures, solid-sphere inertia, measured trajectory envelopes
and a bound on all adverse changes. The checker below independently
exercises 21,417 exact signed point-impulse cases.

## Held-out falsification, not qualification

The original 20 numerical trajectories (37,692 samples; 2,441 seam
updates) are pinned by SHA-256. No new simulation or actual hardware
trial is performed. In a leave-one-whole-run-out diagnostic, the maxima
of adverse single-step changes and negative slip, and the longest seam
duration, come only from the other 19 runs. The cut state of the test
run is its observed input. Exactly 18/20 pass all assumed bounds; one
held-out run has a larger adverse step, another has 14 samples with
more negative slip. The uniform per-step maximum times the duration
cannot certify positive translation in ANY of the 20 cases, neither
with the ledger nor with direct velocity.

As a secondary, explicitly exploratory diagnostic after that failure,
use the maximum cumulative adverse variation over each training
trajectory rather than multiplying the maximum by duration. All
20 numerical lower-bound margins are positive (minimum 0.419846 m/s
for the ledger and 0.416677 m/s for direct translation), but 18/20
pass the ledger budget and slip assumptions, and one held-out run
also violates the direct cumulative bound. Positive computed margins
cannot rescue failed assumptions. These related nominal simulations
are not independent population samples. Neither diagnostic validates
a universal error law, and the ledger has not been shown to give a
generally tighter bound than direct translation.

Next measurement: report contact point relative to the marble centre,
signed vector impulse, body identity and any non-contact angular or
linear changes at each update, preserving original replay identity.
Freeze an admission envelope, measured geometric contact windows,
and independent residual bounds before validation. Do not fit a
constant to failures and call the result a physical certificate.

Reproduce: from this directory run
`lean -DwarningAsError=true RollingBudget.lean` with Lean 4.24.0,
then `python verify.py > summary.json`. The raw receipt remains in
the parent directory. No stock VTech qualification or gate change.
