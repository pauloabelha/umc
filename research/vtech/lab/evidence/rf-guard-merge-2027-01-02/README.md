# Guard: both alternatives into the shared confluence

Candidate installation of the 2-RF DECJZ graph. Two identical RF definitions
mount in one Rapier world, at (0,0,0) and (8,-.30,0) metres.
The outer connection shapes use the existing frame compiler. The Merge is
the existing experimental passive Y, **not** the stock T-16.

The existing A.R0→B.READ and B.R1→B.FLIP paths remain mounted.
A.R1 descends through two ramps into M.left; B.Done descends through a
five-part route into M.right. Their elevations put the branches beneath the
previous forward route. The same C traverses the physical guides.
M.out is an internal frontier, not the public decremented exit.

## Screen

81 approach configurations (three merge heights, three positions,
three A ramp lengths, three B ramp lengths). 54 show no newly observed
strict triangle piercings, 27 do. On the selected approach,
24 of 24 nine-/ten-wheel return configurations show no new static
piercings. Static screening does not check swept clearance, the close
details within each mounted RF, clip/housing fit, stability, or stock
geometry.

A candidate powered return starts at M.out and ends at the A.FLIP frame.
Its nominal nine wheels gain 1.62 m, with 0.132 m net downward transport
to the A inlet. The source-sorter seam has explicit 0.761530 mm relief.
The nine wheels do not constitute a verified minimum. A passive uphill
entry, if used, converts some incoming kinetic energy into height; it
does not generate energy.

## Replay

From repository root, run screen.mjs and live.mjs in this directory.
Arguments for the latter (duration, poses, optional flags) are:
- 440 0001
- 440 0100
- 480 0001 --complete
- 550 0100 --complete
- 440 0000 --complete
- 440 0001 --complete --rise=.24

Pose order BX BY AX AY. Both helpers in each RF are initialized once and
remain in the world. The input C is admitted once; no body is re-seeded
at any join. The runner observes actual frame crossings. At a terminal
observation, it removes only C, waits for all residents and phases, then
records readiness. The partial execution's M.out terminal is an experiment
frontier, not a Guard operation. The complete layout's actual external
terminals are B.R0 (Zero) and A.Done (Decremented).

## Observed results

- A=1, B=0 (poses 0001): one continuous C crosses A.R1, both ramps,
  M.out. Ready with BA unchanged at 01 (internal frontier).
- A=0, B=1 (0100): same C crosses A.R0, all five forward parts,
  B.R1 and all fourteen B feedback parts, B.Done, all five B approach
  parts, M.out. All four helpers are held and both phases restored.
  A has not yet flipped, so state is BA=00 (not the required final 01).
- With all five physical links installed, input 0000 still reaches Zero
  in the exact same series of crossing events and at the same readiness
  tick as the previous two-link installation. Both digits unchanged.
- Complete candidate 0001, downhill entry to nine-wheel return:
  C reaches M.out and crosses the first route outlet, then escapes
  at the first wheel. M.out forward velocity 2.425 m/s.
- Complete candidate 0100, same downhill entry: C reaches M.out at
  1.430 m/s, crosses all seventeen return outlets, including the actual
  A.FLIP boundary. Inside A, after merge2 and merge3, C unexpectedly
  takes D.right instead of reaching the barrel. No public exit at 550 s.
- Complete candidate 0001, 0.24 m passive uphill entry with eight wheels:
  C crosses all sixteen return outlets into A.FLIP, then takes D.right,
  not the barrel. It enters another outer loop and does not complete
  by 440 s. This is a physical failure, not successful DECJZ. The two
  approach speeds are materially different; the uphill setting is not
  asserted to admit both histories.

The first merge transport and both outer return boundary crossings
are now demonstrated. **No nonzero complete Guard operation is verified.**
Next isolate A.FLIP's receiving geometry and its state/readiness at
merge3; compare actual phase and velocity against the earlier B.FLIP
success. Do not merely increase elevator power or count. The existing
interactive book should still flag complete Guard physics as unbuilt.
