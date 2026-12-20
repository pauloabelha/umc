# A clearanced tandem pose stalls at the second inlet

The one-dimensional support test allows every rotor phase (a sphere
bounds each moving compound). It places the matched second ferry at
z=681 mm, with at least 2.422 mm between the complete assemblies.

Both arms preserve the exact blind mouth and first rotor contact.
The first crest is reached at 5.196875 s without the second ferry and
5.197917 s with it. Without the second ferry the ball crosses the
virtual second inlet at 5.257292 s, then falls; that crossing is not
an actual handoff. Installed, the ball contacts the second inlet
floor but never crosses the second inlet plane. At the 12 s timeout
its COM is (-271.806,-54.720,670.583) mm, moving at roughly 0.130
mm/s. No second rotor contact or crest occurs. The receipt does not
identify the final active contact pair or unique cause of the stall.

This is a qualified geometric separation and a failed dynamic
handoff at one fixed pose and phase, not an impossibility result.
No guide, geometry tuning, or reinsertion was used.

From UMC root:
```sh
D=research/shared-toggle/tandem-spaced-next
(cd "$D"; sha256sum -c frozen.sha256)
bash "$D/check-clearance.sh" | cmp - "$D/clearance.json"
bash "$D/reproduce.sh" | cmp - "$D/receipts.json"
```
