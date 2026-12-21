# Isolate the rotary-pad contact

Freeze before execution. The previous fixture collided at an end of a
55 mm transverse shaft. A vertical force there has a moment about the
bar's permitted hinge axis and a larger moment about a forbidden axis.
Compare the same pad push at the original off-axis location, at the center,
and through two symmetric pins. Use no rails, tray or ball. Preserve the
hinge, pin sweep radius, spring target, spring constants and solver scales.
Use slow 1 s press, .5 s hold, 1 s lift, .5 s settle; both 960 and 1920 Hz.
The modeled pad remains kinematic; the paddle can move only via contact.
Repeat each with the same pad as a sensor. Center push is diagnostic only:
a real pad at that location would share the ball's path.

Log the actual hinge angle, sphere-box signed distance (exact analytic
formula for upright axis-aligned pad), contact normals and net off-axis
driving moment computed from vertical impulses. A valid pressed pose is
≥75°, penetration at most .25 mm throughout the final .25 s of hold,
and positive pad impulse. It must recover to ≤5° by the end. Cut controls
must remain ≤5° and record no pad impulse. Classify contributions without
assuming a centered diagnostic is buildable. If replacing the single
pin by a symmetric pair clears these gates, it still must use the
unchanged production drive profile and solid rails before a ball test.

After the first observations, freeze one contact-law sensitivity test:
same three layouts, same strokes and acceptance, no rail or body changes.
Compare the existing solver default, and explicit contact natural
frequencies 120, 480 and 960 Hz at both timesteps. These are numerical
sensitivity probes, not candidate material properties. If an isolated
result passes only at a high setting or one resolution, do not infer
manufacturability. Keep matched cuts and the full signed-distance gate.
