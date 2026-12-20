# Axial inertia perturbation reproduces retention

Keep the tip, pocket, contact coefficients, damping and each run's inlet
unchanged. For each split-left writer, calculate the axial moment about
the pivot by taking Rapier's effective inertia component zz at its center
of mass plus m·(cx²+cy²) (parallel-axis theorem). Add a constant diagonal
axial inertia term at the pivot with **zero extra mass** until the measured
moment matches that of the shared shaft, before any ball is introduced.
The check requires relative error <10⁻⁴ (actual maximum <2×10⁻⁷).
This is a simulator-only intervention on one inertial degree of freedom,
not a physical ballast. It does not reproduce all mass couplings of the shaft.

| Active extractor architecture | Moment kg·m² | Releases | Midpoint | First finger contact |
|---|---:|---:|---:|---:|
| Split control | 2.62577e−5 | 6/6 | 0.364 s | 0.489–0.492 s |
| Same split plus additional axial inertia | 3.90607e−5 | 0/6 | 0.464–0.465 s | 0.619–0.622 s |
| Shared shaft | 3.90607e−5 | 0/6 | 0.477–0.480 s | 0.635–0.638 s |

The 48.8% increase in moment alone suffices in this model to switch the
isolated split writer from release to retention, without missing the
finger or failing to cross center. All arms have one write and roughly
the full ±0.82 rad stop span; raw receipts include the actual extrema.
Every finger-sensor comparison has zero release. Both bits and
960/1920/3840 Hz; no design was tuned between arms. Far split readers
retain the original position; shared readers read the complement
under writer load. The result does not identify a unique cause in the
shared layout, prove a positive hardware solution, or imply an unloaded
remote write. It supports a physically consequential inertial design
constraint over the ruled-out alternatives of gross noncontact or no flip.

`UMC_REPO=/path/to/umc node inertia.mjs > rerun.json` regenerates 36 rows.
