# Integrity correction: compare the same marble mass

The simulation traces remain valid for their actual settings, but they
cannot be compared across this mass difference as though they were the
same marble. The 9 mm radius alone does not set mass.

The delivered moving-pocket and its corner trace create the dynamic
marble collider without an explicit density. The measured backend
default is 1 kg/m³ (approximately 3.05 mg at 9 mm radius); the isolated
sustained pocket explicitly uses 1000 kg/m³ (approximately 3.05 g).
Neither value is a measurement of a stock VTech ball. The latter is a
declared reference assumption for new dynamic work. Length unit is
not a substitute for an explicit density.

Source audit, grouped by marble collider construction:
- Explicit 1000: contact screen and its diagnostics; sustained pocket;
  pocket release and axial-clearance variants; guide variants; the
  standalone fixed cup outlet.
- Implicit default: fixed and moving vane capture; joined and centered
  cam; fixed-well raised-side routing (both versions); direct moving
  cup fit; raised transfer chute; moving-cup capture/drop and its trace.
  Those dynamic results must be labeled light-marble diagnostics until
  the same geometry is rerun with a documented reference mass. Fixed
  bodies are a different category; no mass-independence is presumed.

Do not overwrite any prior receipts. Matched density-only interventions
and proposed geometry are separate. A gate failure at the default
density is not automatically a failure at reference density, and a
pass at default density is not evidence of heavier-marble operation.

Follow-up tested both selected moving geometries at explicit 1, 1000,
and 2500 kg/m³. In the heavier set the simple vane failed 16/36 by
flipping too early; the orthogonal same-shaft selector held state and
reached the **fixed catch wells** in 54/54 at each density. This is not a
matched comparison between geometries or evidence of reaching the actual
moving pocket. [Paired experiment](selector-density/README.md).
