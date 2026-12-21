# Earlier speed did not buy a faster read-to-blind handoff

One 12 mm smooth sag in the outside return changes only the height
profile of D's physical ribbon. Because it rises back to its original
height before the narrow neck, no new energy is available to finish
the trip. Layout, latch, lift, release and the 15 s deadline stayed
fixed. Full fixed/swept nominal static screening passes; only the
same effectively zero ferry floor mating contact is present.

**Intact failed; the rotor-removed control passed.** Both intact runs
(D and E) have exactly the same original R exit (0.836458 s), powered
contact (0.946875 s), and crest (4.194792 s). E covered the long east
section in about **1.35 s instead of 3.50 s** (times bracketed by the
50 ms sampled trace) and reached the outer northbound recovery at
right ~3.9 s earlier. Nevertheless, in the climbing eastern turn the
ball lost progress: at 8.55 s its center was 68.657 mm above the datum
origin, 2.274 mm below the eventual supported plateau, with horizontal
speed about 0.023 m/s. Between 8.55 and 8.60 s it reversed direction
instead of finishing the climb. At the original deadline it was still
on the outer northern leg, moving backward (−Z), and never crossed B.
The safe approach speed screen cannot pass without a B visit.
Attribution is limited to this part of the path; this trial does not
separate rise-induced turning back, contact losses and roll dynamics.

The matched rotor cut preserved original R and fell below −0.65 m
at 1.613542 s with no B visit. No ball replacement or steering occurred.
Only the left launch feeds this assembly. No right-side mirrored assembly
or new geometry was tested after the failure. Do not infer a time
improvement to the actual B port, a general impossibility for sagged
tracks, or a reusable caller. In the baseline we still have only D's
late diagnostic R→B, not a qualified 15 s handoff or any B→R.

From this directory:
```sh
sha256sum -c frozen.sha256
sha256sum -c receipts.sha256
./assemble.sh static | cmp - static.json
./assemble.sh physics | cmp - <(gzip -dc receipt.json.gz)
```

Both static and full dynamic receipts matched byte-for-byte on fresh replay.
