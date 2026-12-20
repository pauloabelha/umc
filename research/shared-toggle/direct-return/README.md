# Why a passive shortcut does not reach the unchanged reader

The pinned blind output is 124.52 mm short of the lowest supported
crossing of the existing read deck, even converting all measured
translational and rotational kinetic energy into height without loss.
At the first powered ferry outlet the same bound is still 101.45 mm
short. This uses the actual collider's top face, not the 73 mm staged
starting position. The ceiling is y + |v|²/(2g) + 0.4r²|ω|²/(2g)
for the modeled uniform solid sphere. The deck bound is the lowest
top-face vertex plus the sphere radius projected onto vertical along
the deck normal. A shorter passive guide alone cannot remove this
deficit. A single direct lift replacing the whole staged train needs
a substantially higher verified discharge than this ferry, or the
reader geometry/actuation must change independently.

The probe adds only a snapshot field. Removing that field exactly
reproduces the archived receipt; the frozen preflight rules out a new
loaded shortcut trial. This is a single left-coupled archived trajectory
at scale one, not all possible launch speeds, all possible reader
entrances, routes with additional external work, or actual hardware.
It does not establish either a lift choice or autonomous return.

```sh
set -o pipefail
sha256sum -c frozen.sha256
bash replay.sh /path/to/umc | cmp - receipt.json
```
