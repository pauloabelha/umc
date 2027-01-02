# Two RF-bit occurrences: downhill forward link

This is a candidate physical experiment, **not stock VTech qualification**.
It reuses the exact installed RF child twice in one Rapier world, with
origins (0,0,0) and (8,-.30,0) metres. The canonical Guard wire A.R0→B.READ
determines the route, not an assumed output label. The five transport
components are connected through the generic frame-route compiler.
The modeled drop is 0.2448025974 m. No powered lift is inserted in this link.

The static search tests 3 radii × 4 leads × 2 source mating conditions,
with a fixed 25 mm descent in each short approach and the remaining drop
in the cross-track. All 12 unmodified cases intersect the actual
A/Y/S0/far floor by a strict triangle-crossing witness. All 12 with the
explicit 0.761530 mm receiving-floor relief clear the new route against
the modeled mounted-child surfaces at initial phase. The relief is the
actual model's 0.751530 mm overhang plus 10 µm, not a stock tolerance.
The static screen excludes constraints inside the existing child
assemblies and does not certify swept volumes, supports, clips, or
physical dimensions. The long tracks are model approximations, not a
stock parts list.

The selected radius 0.135 m and lead 0.30 m are an interior candidate,
not a fit to a target success rate. Two nominal histories admit a single
C at the real A.READ entry after all four resident B marbles are held.
The same C rolls through A, crosses A.R0 and all five outer track
outlets, then physically enters B and exits B.R0 (poses 0000) or B.R1
(poses 0100, in the B.X B.Y A.X A.Y convention).
Both preserve every data rocker, all four helpers return, and the phase
rockers restore. At the last forward track outlet the marble has taken
8.480208 s from A.R0. The B.R0 terminal is the Guard's Zero outlet; B.R1
is only the frontier of the forward-only experiment, not the Guard
decrement output. We remove C only at that measured terminal/frontier
and continue the same physical clock until helper readiness.

Replay (from this directory, with repo dependencies installed):

```sh
node screen.mjs > /tmp/rf-forward-screen.json
node live.mjs 320 0000 > /tmp/rf-forward-0000.json
node live.mjs 320 0100 > /tmp/rf-forward-0100.json
node verify.mjs
sha256sum -c SHA256SUMS
```

The nominal simulations are independent, so they can run in parallel.
No success probability, repeated-request robustness or complete
two-RF Guard implementation follows from these two trajectories.

## Both known Guard links in the same world

The original six-wheel B.R1→B.FLIP candidate is also mounted with the
five-part A.R0→B.READ link. The combined static screen finds no new
triangle intersections against the modeled child surfaces or between the
two added routes at initial phase. For poses 0100 (BA=10), the same C
traverses all 19 transport outlets in order without a seam reset. B.R1
occurs at tick 267720, B.FLIP is reached at 298965 (32.546875 s later),
B.Done at 336474. Actual retained parity becomes BA=00; all four B
helpers and phase rockers are ready at tick 362221 (375.813542 s after
admission). A is not yet flipped. B.Done is an internal frontier, not
Decremented. The remaining three outer links and the merge are absent.
This is not a complete physical DECJZ result.

To replay the extended installation, use:

```sh
node live.mjs 500 0100 .30 .135 --feedback > /tmp/rf-forward-feedback.json
```

The zero case with both links mounted is byte-identical to the forward-only
zero case. Replay it using `node live.mjs 320 0000 .30 .135 --feedback`.
The two shapes now live in the shared `booklet/returns/guard-routes.mjs`
library; a regression test compares the lifted route against the archived
geometry body-for-body. The original return evidence is unchanged.
