# Fourth powered tier

The third-tier support placement repeats once in an otherwise
unchanged counter. The prospective nominal static gate passes:
0.049354 mm nearest fixed SAT approach, 9.255 mm separation
between adjacent complete ferry envelopes, 13.720/7.082 mm
from the plate to the two rotor sweeps, and 179.736 mm
nonadjacent longitudinal separation. A linear lateral projection
at both support lips uses the actual third-crest bracket velocities
and offsets. This is nominal collision geometry, not a kit
manufacturing tolerance.

## Same-body outcome

All **8/8** intact trials (four original bit presets at both rates)
reached all nine directed apertures with the same ball. The expected
word was present at the crest and 250 ms afterward. Fourth crest
occurred at 17.2057–22.2078 seconds from the original launch.
All **8/8** fourth-plate-only cuts passed the preceding three tiers
but crossed neither fourth inlet nor fourth crest in 36 simulated
seconds. The cut retains all four ferries and their drives. Cut
balls settle near x=−1.85260 m, short of the fourth inlet x=−1.863 m.
No slide or feedback path returns to a gate in either arm.

All 16 lane and collector observations exactly match the matched
three-tier receipts. Six of 16 observations at each of the five
prior lift checkpoints match byte-for-byte; the other shifts all
meet the frozen prefix gate. Maximum nonzero time shift is
5.208 ms and maximum height/lateral change is 0.3367 mm, both
inside 8 ms and 0.5 mm. This is not invariance of the prior
physics trajectory.

Fourth crest COM is +11.113–11.123 mm above datum and +15.301–15.316
mm lateral in global Z; after-bracket velocity is (westbound)
X −0.3394…−0.3380, Y −0.0618…−0.0615, Z −0.1714…−0.1704 m/s.
See the receipt for spin and time brackets.
These nominal results are not phase, hardware or tolerance sweeps.

The geometric fourth crest datum y=178.861 mm is 58.861 mm
above the reader inlet. Its direction still points west, away
from the reader, and the supported path and arrival conditions
are not yet demonstrated. The separate [passive return
proposal](RETURN-PLAN.md) does not implement or count a return.

```sh
cd research/shared-toggle/counter-fourth-ferry
set -o pipefail
sha256sum -c frozen.sha256
sha256sum -c return-plan.sha256
node preflight.mjs | cmp - clearance.json
node replay.mjs ../../.. | cmp - receipt.json
```
