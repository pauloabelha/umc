# A wider passive seam between the first two powered tiers

Relative to the rejected prior-width plate, the high-Z edge extends
by 7 mm; the second ferry uses the intact prior relative pose, without
moving the upstream collector or first ferry. The replacement passes
the prospective nominal static screen. Complete longitudinal
ferry-to-ferry margin is 9.255 mm. The nearest fixed-body SAT witness
is 0.049354 mm (both floor lips), and both all-phase rotor projection
clearances are 13.720 and 7.082 mm. Across the 20.90 mm top support
span, the lip drops 0.3777 mm. The least projected lateral edge
distance is 12.215 mm for the 11 mm full-radius gate (just over
1.2 mm reserve). These facts are nominal and do not certify material
fit, manufactured mount precision, or contact with the bridge.

## Integrated outcome

**8/8** intact runs reached all five directed apertures in order with
one ball, the expected physical hinge word at each gated checkpoint,
and the same word 250 ms after the second crest. All four older bit
values passed at both 960 and 1920 Hz, including wrap. The
second crest occurred at 9.2016–14.2052 s after initialization.
**8/8** bridge-only cuts preserved the selected branch, collector
entry and first crest, but never reached even the second inlet in
24 simulated seconds. Both ferries and their drives remain present
in the cut runs. The cut ball settled near x=−1.45059 m, before the
second inlet plane at −1.461 m. This supports the physical importance
of the bridge, but the observer does not identify which bridge
contact in the solver caused the difference.

The second inlet COM crosses 10.985–10.999 mm above datum and
+6.436–+6.846 mm in Z, with −0.212 to −0.194 m/s in X and
−0.178 to −0.176 m/s in Z. Second crest COM is 11.113–11.123 mm
above datum, at +15.299–+15.311 mm in Z. Its heading is still
strongly sideways: X −0.3394 to −0.3379, Y −0.0618 to −0.0615,
Z −0.1717 to −0.1710 m/s. Outlet velocity varies little across
these exact presets, but no phase, tolerance or lifetime sweep
was run. Integrated two-tier transport does not demonstrate a
third tier, a return to the gate, or physical kit operation.

The intermediate physical seam drop is ~0.380 mm at its named
ports. The second crest datum is (−1.641, 0.059620, 0.086264) m.
Even three nominal one-cell elevators would fall below the original
+0.120 m inlet datum if another seam costs a comparable drop, before
allowing any routing margin. This is a head budget, not a proof
that a modest rise driven by residual motion, a taller transport
mechanism or a different arrangement is impossible.

## Reproduce

```sh
cd research/shared-toggle/counter-second-ferry-wide
set -o pipefail
sha256sum -c frozen.sha256
node preflight.mjs | cmp - clearance.json
node replay.mjs ../../.. | cmp - receipt.json
```
