# Empty rotary intake rejected

This is a short-travel alternative to the failed equal-displacement
slider. At the nominal contact angle of 80°, the 7 mm pin moves 6.89 mm
vertically, while the theoretical lower blade edge reaches about 25.86 mm.
That equation is only a geometry target, not proof the pad gets there.

The empty Rapier tests (0.20.0 on Node 24.24.0) reject the candidate:

- Initial paddle stays near 4 mm open. The shaft actually receives an
  impulse where it meets a guide wall. Lowering the solid wall tops by
  4 mm eliminates all recorded guide force but does not open the door.
- Making the pad deeper, with no change to its underside, likewise fails.
  At 1920 Hz and 1.60 s with the deeper pad, the pin center is about
  28.90 mm high, while the pad underside is about 26.61 mm high. The
  pin lies inside the pad's axial and lateral projection. This positive
  overlap is a solver/fixture failure, not evidence of physical opening.
- The lighter torsional spring and 16 solver iterations do not rescue
  either rate. The best minimum lower-edge clearance across a bottom
  visit is under 7 mm (required 23 mm); all pad cuts stay closed.

Replay all 36 worlds and verify identical raw SHA-256:

```sh
d="$PWD/research/shared-toggle/lift-rotary-gate"
for pair in probe:original relief:relief pad-depth:depth load:load; do
  node "$d/${pair%%:*}.mjs" > "/tmp/umc-rotary-${pair#*:}-repeat.json"
done
(cd /tmp && sha256sum -c "$d/raw.sha256")
```

Do not run the loaded gate with this paddle. Next isolate a paddle/pad
pair without rails, motor or tray and compare contact surface normals
and overlap against rigid geometry under a slow prescribed displacement.
That distinguishes a defective narrow-pin contact fixture from return
spring loading. An ordinary captive roller/cam seat is a separate
candidate; it must still pass the unchanged short-stroke envelope before
use in the frozen ball cases. No ball, full delivery or hardware claim.
