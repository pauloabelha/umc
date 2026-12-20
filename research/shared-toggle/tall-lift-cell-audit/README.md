# Follow one ball through the isolated tall tray

At 960 Hz the observer saw eight 60 mm center-cell changes in the
powered run and one in the disabled capture control. Both began in
`(-4,-2,8)` and entered `(-4,-2,9)` at tick 86. Only the powered
ball climbed four cells at fixed horizontal indices and then changed
cells during tipping and discharge. At release tick 2768 its center
was in `(-4,1,7)`; the required reader inlet is near `(1,1,0)`.
The tracked sphere did not return to the reader. The largest sampled
step was 1.067 mm; no consecutive samples differed by more than one
cell face. A change at tick 86 is bracketed by samples 85 and 86, not
located exactly within that interval. Unseen within-tick excursions
and the space occupied by the sphere beyond its center are not ruled out.

The observer replay retains the two original mechanical receipts
byte-for-byte. This is a physical-simulator observation of a staged,
prescribed and off-grid fixture, not a declared semantic path, an
installed component footprint, or experiment on a working kit.
A registered successor should predict its occupied cells, show the
same ball arriving from the blind outlet and passing into the reader,
and report physical crossings separately from semantic event times.

```sh
cd research/shared-toggle/tall-lift-cell-audit
sha256sum -c frozen.sha256
set -o pipefail
node replay.mjs ../../.. | cmp - receipt.json
```
