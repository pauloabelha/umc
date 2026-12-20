# Slotted release on the shared shaft: integration fails

Add the spherical finger and split walls and floor at the near end of
the gravity-write/far-read shaft. The same fixed-time reader arrives at
1.2 s with no ball- or shaft-triggered command. Require one writer flip,
post-midpoint first finger contact, ball clearance >30 mm from the near
station in z, last writer/rocker contact before 1.1 s, settled bit at read,
and physically caught far ball in the expected well. The split control
has equally initialized separate shafts, so its reader must keep the
old state. A finger sensor is the no-release control. Both initial bits,
960/1920/3840 Hz, 3.054 g balls.

The finger lies in z = [−68.5, −64.5] mm. Near rail/wall bands are
[−85, −71] and [−59, −45] mm. The rigid rod spans [−39, 39] mm while
the far vane spans [40, 90] mm. Split rod termini are also outside the
near band. Thus nominal clearance under pure rotation about z is at
least 2.5 mm and independent of shaft angle. No solver contacts of
extractor against the moving cup, rod or far vane occurred.

| Shaft / finger | Writer releases | Far catch reads expected value | Full condition |
|---|---:|---:|---:|
| Shared / active | 0/6 | 6/6 complement | 0/6 |
| Shared / sensor | 0/6 | 6/6 complement | 6/6 loaded controls |
| Split / active | 6/6 | 6/6 old | 2/6 with near settled at 1.2 s |
| Split / sensor | 0/6 | 6/6 old | 6/6 loaded controls |

In the shared active arm, the loaded write crossed at ~0.48 s, finger
contact occurred at ~0.64 s, and the writer stayed captive throughout
2.2 s. This is not a miss of the finger. Split arms differ in inertia
and transit time, so the difference does not identify which mechanical
parameter caused retention. Earlier unloaded release on a shorter
rocker cannot be combined with this loaded far read to claim a working
whole. Keep this negative; no further tuning in this lane.

`UMC_REPO=/path/to/umc node unloaded.mjs > rerun.json`.
