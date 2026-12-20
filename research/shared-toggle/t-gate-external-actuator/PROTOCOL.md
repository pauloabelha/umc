# Open-gap shared rocker preflight

Linked design only: move the two inner fixed cheeks out of the inter-rotor gap and into the solid outer supports (omit the redundant collider copies). Move both remaining solid outer cheeks 4 mm outward on z. No shaft traverses any cheek. Unchanged hinge, rotor profiles, shaft, drop, masses, collector, time step, friction, and contact handling. Side view along z:

    outer cheek | read rocker ======= blind rocker | outer cheek
                      R chute              B chute → collector

This sacrifices the original inner lateral guides; the original branch replay, not a clearance estimate, decides whether this is acceptable. For both start detents empty sweep must reach <−0.39 and >+0.39 rad without any solver contacts. Only then run eight R passes per bit and coupling condition (32/32 required), with original release fixture and no state reset. Only then run BR and BBR with disengagement controls using the same original rules. No retune on this challenger.
