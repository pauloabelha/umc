# Axial aperture: rigid clearance, near-contact gate still fails

Cut exact 6×6 mm openings in the crossed read-back and blind-front
cheeks; model each retained slab as four solid rectangles. A 2 mm square
rod leaves at least 1.586 mm nominal radial gap under exact axial rotation.
The 22 mm marble cannot fit through an unobstructed 6 mm opening.
Nevertheless both empty sweeps recorded solver contacts and failed the
declared no-contact gate. Both reach approximately ±0.4 rad; no observed
stall. No populated pass or blind test was launched, and geometry and
solver settings were not changed after the result.

A second observer-only run identified distances +0.961…+1.975 mm, all
positive, with zero stored normal impulse at every sampled contact-manifold
point. Rapier exposes manifold impulses, not individual solver-point impulses.
Maximum measured pivot displacement from the specified axis was
1.94×10⁻⁵ mm. This is evidence of near-contact bookkeeping at these
settings, not a demonstrated physical obstruction of the holes. The
protocol still rejects it; a prospective future test can distinguish
true force-transmitting obstruction from positive-distance contact entries
but cannot retroactively qualify this prototype.

Reproduce untouched integration from UMC checkout root:
```sh
W=$(mktemp -d)
cp -r src package.json "$W/"
ln -s "$PWD/node_modules" "$W/node_modules"
python "$D/instrument.py" "$W"
cp "$D/probe.mjs" "$W/"
node "$W/probe.mjs"
```
For the extra trace use `instrument-distances.py` on a fresh copy and
replace `hits:[...hits],pass:` in the local probe by
`hits:[...hits].map(JSON.parse),pass:`.
