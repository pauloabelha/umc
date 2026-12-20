# One powered same-marble read → blind handoff

**Frozen 15 s acceptance: failed intact; matched rotor cut passed.**
**Separate diagnostic:** physically observed the whole nominal R→B
transfer with the original marble, but too late to qualify the frozen
gate. Geometry, phase, release and observations of the prefix are
identical between the runs. This tests one original left detent at
960 Hz in Rapier, not the mirrored start, hardware, B→R, or a loop.

| Observation | Simulated time | Shared hinge |
|---|---:|---|
| R's original left outlet | 0.836458 s | right, exactly the isolated baseline |
| Earliest actual powered-rotor contact | 0.946875 s | right |
| Sole ferry's original outlet crest | 4.194792 s | right |
| Frozen deadline, still traveling west at 0.1015 m/s | 15.000000 s | right |
| Original B inlet, directed +Z | 15.800000 s | right |
| Same physical compound rocker, from B | 16.283333 s | right on contact |
| Original B collector aperture | 17.080208 s | left |
| Uninterrupted left hold after exit | 17.330208 s | left |

The original 5 g/22 mm ball enters B with −6.061 mm lateral and +10.981 mm
vertical offset from its actual datum and +0.07219 m/s forward speed.
With only the added rotor removed, the left R output is unchanged and
the marble falls below y=−0.65 m at 1.613542 s, with neither crest nor B
entry or extra hinge action. The active rotor ran open loop from t=0,
without shifting phase, pose rewrites, reinsertions or observer feedback.

**Why the short splice became a long return.** The measured low read
exit cannot get anywhere near B's height with a passive chute alone.
The unmodified raised tray of the chosen ferry and the reader's back
cheek jointly block the shortest local wrap. The supported D candidate
routes around them with one outside approximately 1.552 m level channel.
Its enclosing lattice-bin range is [−6,7)×[0,2)×[−4,3), not a claim
that each cell is occupied or has a released builder-ready joint.
Only supported gate/ferry exit mates are permitted; the final blind
deck lip is trimmed by 1 mm. The A/B/C static failures and D clearances
are kept separately. D has no overlap in the frozen fixed-bodies
and full-turn swept-envelope screens apart from the permitted
numerically zero floor contact at the sole ferry crest. The passive
narrow neck changes the geometry, not the B aperture test.

The result is limited by transit time and size, not a detected jam.
Both ferried and unpowered traces are fully physical contact simulations,
but the model's fixed supports, ideal motor and continuous custom
return channel are not real parts. Next, if this topology is pursued,
reduce the long level return before repeating the other detent and
connecting B→R. A genuinely reusable caller still needs B→R plus
repeated-caller and split-storage controls without any intervention.

```sh
sha256sum -c frozen.sha256
sha256sum -c diagnostic.sha256
for variant in A B C D; do
  ./snapshot.sh "$variant" | python screen.py | cmp - "static-$variant.json"
done
./replay.sh | cmp - <(gzip -dc receipt.json.gz)
./diagnostic.sh | cmp - <(gzip -dc diagnostic.json.gz)
```

Fresh replays of all four static screens and both dynamic receipts matched
byte-for-byte. Every sampled trajectory row in the primary 15 s run and cut
also matched the corresponding diagnostic prefixes.
