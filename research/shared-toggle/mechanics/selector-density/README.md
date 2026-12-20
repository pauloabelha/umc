# Density correction does not erase the orthogonal result

The original selector scripts did not assign density. Explicit 1 kg/m³
reproduces every original outcome exactly after deleting the two new
fields. Rapier's measured masses for the 9 mm-radius ball are
3.0536 mg (1 kg/m³), 3.0536 g (1000 kg/m³), and 7.6341 g (2500 kg/m³).
The second matches the existing sustained-pocket model; the third is
a sensitivity point, not a claim about a commercial marble.

No geometry, damping, timestep, perturbation, initial pose, comparator,
or acceptance check changes. Each denominator includes both states
and the original offset/speed/rate grid.

| Test | 1 kg/m³ | 1000 kg/m³ | 2500 kg/m³ |
|---|---:|---:|---:|
| Fixed selector, throat exit | 36/36 | 36/36 | 36/36 |
| Simple moving vane, no flip | 36/36 | 36/36 | 20/36 |
| Orthogonal same-shaft selector, retained catch and no flip | 54/54 | 54/54 | 54/54 |

Every sensor/removed control failed to catch at every density. The
simple moving vane's least original-side angle at 1000 kg/m³ is 0.2895
rad, well below the uninformative default result (~0.7848 rad), while
16 heavier cases cross before the measured branch receipt. The
orthogonal case's minimum original-side angle is 0.7081 rad at 1000
and 0.6505 at 2500, no crossings. The selector subassemblies use
different poses and catch criteria; their contrast does not isolate
which mounting detail caused the difference. The orthogonal case
still uses fixed catch wells, not delivery to a raised rotating
pocket or a completed toggle.

    for f in fixed moving orthogonal; do
      for d in 1 1000 2500; do
        UMC_REPO=/path/to/umc MARBLE_DENSITY=$d node "$f.mjs" > "$f-$d.json"
      done
    done

Raw records preserve all 756 per-trial outcomes. Treat any other
older test with an omitted density as default-mass until separately
audited. Do not overturn negative results or assume density alone
would resolve them.
