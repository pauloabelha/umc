# Connected receiver seam diagnostic (frozen before execution)

Test the existing unmodified nominal T-gate collision model, with a
300 mm default StraightTrack at each outlet. Use the actual Circuit
constructor and exactly coincident, opposing port frames. The left
track is rotated pi around y. Both tracks are source-defined nominal
boxes, not calibrated or stock-fit parts. No catcher, lift, support,
teleport, timed release or altered hinge is added. Each run uses one
new marble and one fresh initial fixture, no reset during the run.

20 runs: x launch center 86,88,90,92,94 mm; y=73 mm,z=5 mm;
radius 11 mm, mass 5 g; both initial poses; 960 and 1920 Hz. Use
a 3 s limit. Retain all records at each tick from the original nominal
exit observer plus read-only solver-contact/normal-impulse aggregate.
Record first original gate public exit, first positive receiver
impulse, first receiver solver contact, first nominal whole-fixture
clearance (x<=-13 or >=193mm), first receiver output crossing, final
rocker pose. A positive receiver impulse before guard disproves an
assumption that the receiver is absent until the bare guard; an AABB
projection overlap alone is only potential interference.

Pass only the nominal connected traversal if gate exits on expected
side, then the same receiver exits on its aligned outward plane with
center y in [0,50] mm and |z-90|<30 mm, correct retained rocker pose
within .01 rad, speed <=.05 rad/s. Escape, wrong branch, time limit
and wrong pose are recorded, not excluded. Never claim an accepted
receiver travel is a fully qualified handoff or proof of robust
behavior. Compare 960/1920 results by exact case identity; no IID
or stock reliability inference. The fixture clearance is not a
new ready admission rule for the composite.
