# A common molded rail for both floor lips and the bridge socket

This custom assembly adds a continuous rigid load path to the previous
seat. The two relieved adjoining floors, two 8 × 8 mm legs, one
8 × 8 × 32 mm longitudinal rail and the socket pillar are modeled as a
single connected material union. The removable deck drops into the prior
socket; the separate asymmetric tab sketch is **not modeled here**.
This is an integrated floor-and-seat subassembly, not a connector for
stock VTech ferries. In a toy it would need to locate into both rotor
housings; the housings are not yet part of this rigid registration.

    upstream floor     removable deck     downstream floor
        | leg |          | socket |           | leg |
        |     |          | pillar |           |     |
        +=============== common rail ==============+

At the five prescribed unions, finite box SAT confirms positive volume
intersection; the smallest negative signed separation has magnitude
3.964 mm. For added bodies the foreign fixed-box clearance bound is
17.193 mm over the inherited ±0.5 mm component translation screen;
the conservative continuous two-rotor z-projection bound is 47.991 mm.
These are bounds for the additions, not new margins on the already
limited bridge deck. Removing the upstream leg breaks the intended
geometric attachment graph. Opening the target seam by 3 mm from a
worst-case prior nominal-offset pose increases the unsupported length to
4.8 mm, rejecting the earlier 2 mm gate. The latter is imposed motion in
the fixture, not a prediction of how a disconnected floor will move.

The legs and rail do not rely on fictitious visual motor bases. However,
there is no joint stiffness or actual one-piece manufacturability check;
the candidate only shows a path through explicit solids. The untouched
walls and rotor drives retain their old coordinates and are not secured
or located by this rail. Also untested: mounting into a full system,
axis rotation, asymmetric deck-key integration, ball motion, robustness
under load, and repeat assembly. Not permission for a loaded test.

The first run stopped at a JavaScript identifier collision; only the
local binding name was repaired and the artifact rehashed before
evaluation. No geometry or thresholds changed.

```sh
sha256sum -c frozen.sha256
bash reproduce.sh /path/to/umc | cmp - receipt.json
```
