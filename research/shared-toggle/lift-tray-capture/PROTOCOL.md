# First supported intake with underside gate linkage

Freeze before execution. Retain the revised narrow-slot gate, scoped Rapier
length unit 0.06 m and +13 mm constant spring target. Replace the previous
imaginary downstream plane with a solid moving tray and end stop. The
upper pad rides on the same open-loop drive as the tray; it starts above
the follower, touching it at the bottom held pose. No code touches the
gate or ball after initial setup. Fixed floor at intake extends to the
tray gap, and the fixed trial starts the ball at the original feed.

Use the existing four arrivals (.05/.30/.55/4.60 s), both 960 and 1920 Hz,
and solid, pad-sensor, barrier-sensor and tray-floor-sensor modes. Count
the same marble only, requiring forward crossing z=.041, within .010 m
of bottom, real positive pad impulse before crossing, and positive
vertical support impulse from the tray floor (not end stop). The first
support receipt must also occur within .010 m of bottom. Late .55 and
4.60 cases must contact the solid barrier, then cross no earlier than 5 s.
Solid cases must cross and get support by 6.25 s, never cross again, and
still receive tray-floor support at height ≥.05 m by 7.1 s, with no ball
fall below y=-.030 m. Extra observation time is for ride evidence, not
extra entry time. Pad and tray-floor cuts must not pass; pad cuts must
not cross at all. The 4.60 barrier cut must enter the unavailable region
before bottom return or otherwise show an uncontrolled loss; a cut with
no observable leverage is not a valid substitute for this control.

A body with correct height is not proof of a held ball. Save raw contact
and crossing receipts, and treat any loss or jam as failure. This drive
does not discharge at top. No timing certification beyond these cases.
