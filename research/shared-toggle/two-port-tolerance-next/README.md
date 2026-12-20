# Locked inlet screen for the downhill two-port switch

All nine displacement/speed configurations pass: 18/18 empty sweeps,
468/468 loaded calls (360 reads, of which 72 are B→R or B→B→R
readbacks; 108 blind passages). The coupled switch changes the read bit
on each of its 54 blind passages; the 54 matched split controls do not.
The nominal (zero offset and zero speed) raw receipt matches the
downhill qualification byte-for-byte. The other eight cells contribute
416 additional calls. Repeated empty sweeps are deterministic and do
not expand tolerance evidence because there is no inlet perturbation
without a ball.

Run from UMC root, with the existing dependencies installed:

```sh
D=research/shared-toggle/two-port-tolerance-next
out=$(mktemp -d)
(cd "$D"; sha256sum -c frozen.sha256)
bash "$D/reproduce.sh" "$out"
for f in "$D"/trial-*.json.gz; do cmp "$out/${f##*/}" "$f"; done
```

The grid perturbs only the staged insertion location and velocity.
It does not qualify a continuous range, settling time, fast or
off-axis arrivals, manufacturing tolerances, hardware or autonomous
transport. The nominal unloaded-hold result is separate.
