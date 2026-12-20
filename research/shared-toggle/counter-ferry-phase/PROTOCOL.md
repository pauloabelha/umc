# Fixed free-running ferry-phase challenge
Frozen before the first physical run. Use unchanged B/counter-sustained fixture,
starts 00 and 11, 960 Hz. The intervention is each rotor's angular position
at physics time zero, corresponding to a constant virtual age relative to
its original drive. All four remain continuously driven at the original speed
and direction for the whole run. The 8 s shaft revolution contains eight
pockets; +1 s equals one nominal pocket pitch. No clock shifts after launch,
observation feedback, retiming, or initial marble pose/velocity change.
The matrix is indexed in cases.json:

- A: all ages zero (nominal replay, must exactly match pinned B).
- B: all +0.5 s, half a pocket (common absolute phase challenge).
- C: independent stagger +0.125, +0.375, +0.625, +0.875 s by tier.
- D: reversed independent stagger +0.875, +0.625, +0.375, +0.125 s by tier.
- Matched return-floor removal at C for both starts. Same isolated world,
  same phase vector at t=0, only the established eastbound floor cut altered.

Run all ten fixed rows, without adding or dropping cases after observing data.
A positive must satisfy the exact sustained B gate: eight correct common
collector completions with two modulo wraps, seven aligned actual reader
visits on original body, every ordered crest/waypoint, and 250 ms retained
hinge state at all completions. Same 42 s checkpoint and 336 s global caps.
Cuts must record the first completion, all four powered crests and east
waypoint, then a physical fall before any return or second completion.
Each nominal zero vector also has to reproduce the corresponding committed
matrix receipt byte-for-byte. Preserve first unqualified seam/time, adjacent
events and pose/velocity history if failed. Prohibit retuning geometry or
robustness claims from a few selected phase vectors. The only allowed sample
count here is a finite discriminating challenge, not a reliability estimate.
Replay row 2 and row 9 after freezing output regardless of their outcomes;
these are 00 stagger and 11 stagger+floor-cut.
