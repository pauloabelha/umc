# From ideal separation to first rocker contact

This stage extends the conditional rigid single-sphere model, not the
empirical solver or actual stock part. The preceding separation contract
gives x in [86,94] mm; y in (63.7,65), z in (69.8,72); downward velocity
positive magnitude in (127,189) mm/s and z velocity in (233,283) mm/s.
It also preserves a relation not visible in the rectangular enclosure:
the center relative to the top edge is r n at detachment, tangent
velocity v t with n=(cos(theta),sin(theta)), t=(-sin(theta),cos(theta))
in vertical/longitudinal coordinates, and v²=rg cos(theta).
This correlated equality is essential for proving no recontact.

## Ballistic motion does not re-enter the inlet

For elapsed time T after detachment let P(T)=r n+v t T−g e_y T²/2
relative to the same edge. Then

    |P(T)|² = r² + (v²−rg cos(theta))T²
                    + vg sin(theta)T³ + (g²/4)T⁴ > r² (T>0).

The quadratic term vanishes at separation. The positive cubic term
proves local departure without support. The floor's downstream tangent
coordinate relative to the top edge is positive initially (angle of
the radius is beyond the original face normal) and strictly increasing:
its velocity projection is positive, and its gravitational acceleration
is positive. If the floor-normal projection stays nonnegative,
the nearest point in the finite inlet box remains the top edge.
Once the floor-normal projection first becomes negative, the
downstream tangent projection there is >r by the norm inequality;
it stays >r thereafter, so even the finite downstream end face cannot
contact the sphere. Side-wall clearance follows from fixed x. This
covers the entire hypothetical free flight, not just a sampled tick.

## First other contact is necessarily with the rocker, in this model

At 5 ms the sphere bottom is strictly above 50.8 mm, the conservative
rotor bound for every hinge angle in [-.4,.4]. The fixed cheek and floor
clearances continue until the first event as follows.

The front cheek is inside y<=48,z<=67. For a time cell [a,b],
a sufficient squared-distance bound to this box is

    max(y_min(b)-48,0)² + max(z_min(a)-67,0)².

Here y_min(t)=63.7−189t−4905t², z_min(t)=69.8+233t,
using independent conservative bounds from the preceding stage.
The monotonic coordinates justify the enclosure on each entire cell,
not merely checking samples. Partition [0,.079] seconds into 790 closed
100 microsecond cells. The Lean finite theorem proves every lower bound
exceeds 11.1² mm², with exact scaled integer arithmetic. Python checks the
tighter rational source bounds independently; its minimum is 128.77 mm²,
at cell 316. Even the rounded Lean rectangle has minimum 126.126 mm².
There is no collision with that cheek on the entire interval.

If free flight continued to 79 ms, y<25 mm. Since y starts above 25,
there would be a first crossing of y=25 before then. At any time up to
79 ms the center z remains inside (68,112), the board's z span; its
rear extent plus radius stays before z=113, the back cheek. Prior to
that hypothetical crossing, lower exit floors are clear because
25−11.1>3 mm. At y=25 the center x is at most 4 mm from the
rotor hinge x=90. For any fixed or moving allowed ideal hinge angle,
the local board y-coordinate has magnitude at most 4*.4=1.6 mm <2 mm,
and its local x-coordinate at most 4 mm<45 mm. Hence the center would
be inside the rotor board itself, impossible without an earlier
contact. By continuity and the prior fixed-body exclusions the
first other contact is with the rocker, between 5 and 79 ms after
separation, strictly before crossing y=25.

This is a hand proof with exact arithmetic support; six axiom-free Lean
declarations include all 790 cell checks. It does not determine whether
the first rotor contact is board or divider, solve the impact or move the
rotor, guarantee a particular logical exit, or prove a real stock model.
No new numerical or physical trials. The earlier frozen solver receipts
include wall contacts and do not validate this whole ideal model;
the ideal flight cannot be used to silently exclude those outcomes.

Reproduce: python bounds.py, Lean 4.24.0 with warnings as errors on
BallisticTransfer.lean, then sha256sum -c SHA256SUMS. The mechanical
assumptions and exact nominal dimensions are from the preceding stages.
