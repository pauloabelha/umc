# Does balancing the blade unload the dock linkage?

Keep the pad profile, follower preload, hinge, rod, travel and all dry
acceptance limits. In an isolated dry fixture, compare a stock blade with
a pair of solid counterweights and supports. This is not a drop-in mount
for the complete elevator. Record all cases at 960 and 1920 Hz.

Each side arm is 3 × 15 × 2 mm, density 65 kg/m³; its center is 7.5 mm
above the hinge. Each weight is 6 × 6 × 4 mm centered 15 mm above the
hinge, with its mass chosen so the arm and weight together cancel half
the blade's first moment. Put the assemblies at x = ±35 mm. Rotation
about x leaves each x interval invariant: weight envelopes are
[32,38] and [−38,−32] mm, outside the ±23 mm lane and separated from
the pad, follower and rod at x = 55 mm. The joined shaft and each
arm's own weight are intentional internal overlaps. This lateral
clearance test does not qualify enclosure or real bearings.

1. With the gate return spring cut in both arms, repeat all five plateaus
   of LOAD-PROTOCOL.md, now balancing only the intervention arm. A
   gravity-effect witness requires at least 6 mN less mean pad reaction
   and 0.15 mm less worst overlap at bottom at both rates; final
   mean angle in the balanced case must be at least that of the control.
   This diagnostic is not a dry pass.
2. On the unchanged dynamic tray profile, use the same explicit torsion
   law in both arms: torque = −I₀(1100θ + 35ω), where I₀ is the original
   blade and shaft inertia about the hinge. This matches nominal
   small-angle stiffness and damping, not the old implicit solver.
   Never let added mass implicitly strengthen the spring. Compare
   intact, pad cut and rod cut at both rates in both arms. Report the
   unchanged opening, hold, reset, clearance and bearing acceptance;
   all six balanced trials must pass before any marble is introduced.

No sensor or scripted angle drives the gate. The pad remains prescribed
as in prior dry trials, so this does not test the actual lift motor or
make any collision, housing or physical build claim beyond this fixture.
