# Declared model socket frames for mounted RF modules

A boundary point does not specify a mating frame. The preceding RF parent height relaxation had explicit mounted points for READ, FLIP, R0, R1 and Done but only a declared READ frame. Resolve this without changing or tuning the mechanics:

* READ is the actual placed passive Y inlet.
* FLIP is the actual T-08 left approach on the first installed merge. Its frame is captured when building the existing channel and transformed with that physical placement; if a cut/displaced approach changes the point, the lookup leaves the frame unresolved.
* R0/R1 are the model sorter far receiver observation planes: local +X, transformed by the existing sorter installation rotation, with position defined at the receiver bed (SI metres).
* Done is the actual phase rocker right receiver outlet frame from its M-08 part definition, translated with the mounted rocker.

All five immutable frames match the existing reported points for each of two actual mounted RF occurrences (252 leaves total). A nested alias reflects its child's frame and refuses contradictory coordinate declarations. The parent still has no connected physical installer, and no marble was routed through its five outer links. Frames refer to the modeled socket/observation apertures, not measured stock tolerances, and they certify neither clearance nor velocity/energy transport. The next work is geometry/energy planning of those five links and observation of whole-world requests.

Run `node research/vtech/lab/evidence/rf-mount-frames-2027-01-02/replay.mjs`.
