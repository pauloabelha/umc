# Relief-cut join: static tolerance recovery, not a return

Keep the same beveled bridge and modify the two neighboring ferry floors:
trim 1.25 mm from the third outlet lip and fourth inlet lip. The deck
is still one connector; the two floor modifications require a custom kit
variant, not stock VTech parts. In a kit, an underside cradle could key
it to the adjacent modules, but there is no modeled cradle yet. The
diagram is the center-lane longitudinal section, not a mounting drawing:

    outlet floor ____ | seam | sloping plate | seam | ____ inlet floor

Frozen exact SAT and center-lane geometry replay: original candidate
passes 3/7 (nominal plus six axial plate offsets), relieved candidate
passes 7/7. Minimum static clearance 0.17233 mm. Nominal 1.3 mm seams
can grow to 1.8 mm; level-edge chord sag is at most 0.037 mm for a 22 mm
sphere. Absolute height mismatch reaches 0.501 mm, including an uphill
step under some offsets. Chord sag does not bound the uphill energy
requirement, and two seam edges may still arrest a slow ball. Also
unmeasured: off-axis capture, exact swept drive clearance for shifted
plate or cradle, manufacturing tolerance, mounting rigidity and combined
errors. No loaded run. This differs structurally from the failed plate
fit but does not yet constitute a child-buildable connector.

Next: freeze a cradle/mount and full swept clearance; verify handoff
with solid versus a removed equivalent, both height signs and a low-speed
case, before committing to downstream return.

From this directory:
```sh
sha256sum -c frozen.sha256
bash reproduce.sh /path/to/umc | cmp - receipt.json
```
