# Asymmetric locating sketch, no shared mechanical datum

Two 2 mm square tabs at (3,0) and (−2,+1) mm relative to the seat
center fit corresponding 2.4 mm square holes in the registered,
unrotated pose. At 90°, 180° and 270°, at least one tab is farther than
0.6 mm on at least one axis from either available hole. The test is
conservative for these exact angles: it even allows each tab to
translate independently by 0.4 mm along each axis, more than the actual
rigid pair could do. This is a plan-view sketch, not manufactured
geometry or an insertion/rotation tolerance proof.

The common datum is **blocked**. In the pinned ferry implementation the
only solid fixed bodies are its seven listed chute/retainer boxes. They
are fixed to the physics world independently. The motor base is in
`visuals`, not `bodies`; there is no shared mounting surface or
attachment geometry joining them to the seat. The ID check is an
inventory aid, not a general feature detector. The disengagement cases
fail the declarative three-interface requirement, not a physical jig
test. Before promoting this sketch, model the housing-to-floor joints
or a custom floor clamp and the common rail, then inspect the entire
stack including orientation error, load, collision and buildability.
No artifacts, results or bounds from the old seat were modified.
No loaded physics was attempted.

    sha256sum -c frozen.sha256
    bash reproduce.sh /tmp/umc-night-integration | cmp - receipt.json
