# Both blind lanes can feed separate powered ferries

This experiment keeps the isolated switch and the prior left ferry pose
unchanged. A second unmodified switch-independent powered ferry translates
635.01885 mm in x; no convergence, added guides, or active switching.
Two powered modules add sixteen simulator bodies. No electrical energy
was measured. Same nominal ball placed once per run; no resupply or phase
selection at the handoff.

Both installed detents crossed their own rotor and crest; neither touched
the other rotor. In both disconnected controls the blind mouth snapshot
is unchanged and the marble never lifts. First intended-rotor contact is
1.344792 s for either side. Crest is reached at 5.195833 s (left) and
5.205208 s (right). Exact positions, velocities, angles, contact stamps
and controls are in the receipt. Crest velocities (world m/s, x/y/z) are
approximately (-.17241, -.06173, .33924) and
(-.17362, -.06239, .34284), respectively.

The upper outlet is still below the starting height. Nominal two-sided
docking does not qualify an autonomous return, tolerance across wheel
phase, destination recovery, a real stock part, or hardware.

From UMC checkout root:
```sh
D=research/shared-toggle/mirrored-return
(cd "$D"; sha256sum -c frozen.sha256)
bash "$D/reproduce.sh" | cmp - "$D/receipts.json"
```
