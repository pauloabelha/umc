# One moving carrier, three separate trays

Instead of merging the routes before an elevator, put three trays on
one carrier. The tray determines the exit lane; its neighbors do not
need motors or a separately timed drive. The collision model uses
one rigid kinematic body with twelve colliders. Its single prescribed
rise and rotation never read ball state. The tray centers are spaced
by one 60 mm lattice cell along the tip axis.

All **18 powered trials** released the original simulated marble from
the loaded tray's own outlet. All **18 disabled controls** retained
it and did not release. This covers three lanes, three arrivals in
the first 200 ms of the initial wait, and two integration rates.
Release was 2.848–2.884 s into the stroke, 71.20–71.70 mm above the
fixture datum, at −0.803 to −0.721 m/s along the outlet direction.
A fresh replay reproduced the full raw trace hash.

This is a staged tray test, **not** a connection to the one-arm
relay. It uses the earlier isolated blind-mouth translational
velocity with zero spin; it does not ingest all six measured levers'
exits or discharge into their required feeds. Passing the reader
deck height is not a port or capture qualification. The 205 mm
stroke has not been qualified as enough for every target, and
the motion ends tipped rather than returning to a proven next
capture. No physical cam, housing, attachment, arbitrary phase,
or stock kit claim. The next gate is a fixed receiving dock and
repeatable drive reset without feedback from the ball.

Reproduce: `set -o pipefail; bash replay.sh /path/to/research/checkout | cmp receipt.json -`.
The archived source digest and a hash of all case records are saved.
