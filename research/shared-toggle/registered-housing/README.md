# A solid copy of the visible motor base cannot register the ferries

The simplest rigid housing datum candidate is the exact visible box,
instantiated as a solid on each ferry. It fails even before the floor rail
or asymmetric bridge key can be attached.

At phase zero, 45 of the 184 solid rotor-child centers witness interior
overlap for every tested relative housing translation in the continuous
±0.50 mm cube, with orientation fixed. Child 14's center lies 2.000 mm
inside its own box and at least 34.272 mm inside the solid base throughout
the cube. Each axis uses the support bound epsilon times the L1 norm of
its unit vector, not corner sampling. World-position rigid transforms
preserve the nominal common interior point for both copies. The local test
also includes the nominal point and is sufficient to reject a candidate even
if the actual combined floor alignment or subsequent drive phase is unknown.

Removing the candidate leaves no housing collider, not a viable interface.
This rejects the **filled render box**, not every hollow/custom housing.
A replacement needs a real rotor shaft/bearing datum and a measured or
explicitly modeled keepout for the motor, loaded marble and neighboring
walls. The driven kinematic rotor alone does not specify that mechanical
envelope. No rail/key attachments, moving loaded test, force claim or
stock compatibility are credited to this failed candidate.

From this directory:

    sha256sum -c frozen.sha256
    bash reproduce.sh /path/to/umc | cmp - receipt.json
