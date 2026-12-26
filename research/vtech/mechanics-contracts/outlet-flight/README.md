# The outlet is not the handoff

A new distinction in the single proposed rocker: (1) public outlet crossing,
(2) separation from the moving rocker, (3) separation from the entire
fixture, (4) arrival in a qualified downstream component. The third is
stronger than the second, and says nothing by itself about the fourth.

The pinned model has seven fixed boxes and the hinged rocker. In mm, the
front/back cheeks span x=[0,180]. The two outlet floors extend slightly
past these planes: half-width 21 + 6/sqrt(1773) < 22, due to rotation
of the 4 mm thickness. Their centers are x=21 and x=159. The approach
floor lies in [56,124]; the wall half-width is less than 9.5.
The prior rocker slab is [44,136], conditional on the ideal fixed hinge.
Thus the entire nominal fixture lies in x=[-1,181], and a radius-11
sphere with center x<=-13 or x>=193 cannot touch it. These bounds
deliberately leave a strict gap. Compare the old readiness rule,
which used the nominal port plane plus one radius.

In the isolated ideal free-flight model, gravity has no x component.
After entry in the clear half-space with outward vx, x(t)=x0+vx*t
remains on that side for all t>=0, until an external interaction.
A first-contact contradiction proves there can be no new contact with
this fixture under these assumptions: any earliest new contact would
occur after a contact-free interval whose linear x motion keeps the
sphere strictly outside the enclosing slab. No such contact is possible.
This is a conditional ideal continuous argument; it assumes existence,
continuous positions, exact fixed bodies, exact revolute hinge and
no other horizontal forces or external interactions. Lean checks the
integer-coordinate projection and monotone-displacement consequences,
not a mechanized real-valued hybrid solution or the first-contact theorem.

## Recorded data, not a physical certificate

The fixture was extracted from the exact pinned nominal source in the
single-component rocker-readiness experiment. No dynamics were rerun.
verify.py computes rational normalized-quaternion AABB projections from
the exported fixed bodies and checks the 100 archived runs. First sampled
full-fixture separation with outward velocity occurred at 24 ticks in
76 runs and 48 ticks in 24 runs (25 or 50 ms after public exit).
All 1,976 suffix samples met the full-fixture predicate and retained
outward velocity. Outward speeds at the selected entry were
0.472812–0.617807 m/s. Relative to continuous ballistic motion from
that sample, maximal coordinate residuals were 0.065, 0.221 and 0.021 mm
(x, y, z, rounded up), over the remaining sampled window. This is
consistent with free flight but does not certify unsampled contact or
the integrator. First sampled entry is not the exact entry time.

At 0.5 s after exit, the ball y coordinate was between -1.229 and
-1.208 m: the standalone fixture has no catcher. This is **not**
a successful reusable physical handoff. A receiver would introduce
new contact surfaces and forces; the proof must be restricted to
the interval before those interactions. A valid receiver must be an
actual mated part with a demonstrably compatible position/velocity/spin
envelope, no unsafe backward rebound, and a complete next-admission
contract. The existing bench resets must not become circuit transitions.

## Reproduction

Use the rocker-readiness pinned source archive and its source.sha256;
geometry source SHA-256 937977bb1394975eed66f171a37a713a2da28e746ab66b8d728260a358cc8640.
Copy extract-fixture.mjs to that source tree's root, run it and compare
with fixture.json. Run python verify.py and compare summary.json.
Lean 4.24.0: lean -DwarningAsError=true OutletFlight.lean.
The proof audit is standalone; no lake integration or stock validation.
