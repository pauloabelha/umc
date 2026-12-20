# Frozen observer-only tall-lift audit

Pin the archived tray replay and its input. Do not change solver setup,
geometry, launch, drive, time step, or acceptance. Append an observer that
reads the same ball after every physics tick and never writes to the world.
Use the reader's world axes and origin, 60 mm grid, and index the cell of
the *center* by floor along each signed axis. Record all sampled changes
through the original first release tick, or the end of the disabled-drive
control. Separately record the maximum center displacement in a tick and
whether any sampled change crosses more than one face (L1 distance > 1).
Report observed consecutive intervals as sample brackets, not exact
crossings, continuous trajectory, or occupied-component membership.

Accept the audit only if the complete original powered and disabled receipts
remain byte-identical after removing observation fields. Require contiguous
observation ticks (including tick zero), with one ball per replay. A disabled
drive is not required to be stationary during capture; it must retain the
original no-release result. No integrated return or physical evidence claim.
