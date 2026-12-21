# Two pinned pivots held the gate open in the dry bench

A single side rod between a vertically driven carriage and the gate
transmitted motion at both solver rates. Removing the rod left the gate
closed. The gate was never actuated directly except by its closing
spring, inherited unchanged from the prior dry test.

| Update rate | Minimum opening in hold | Peak pin residual | Reset error |
|---|---:|---:|---:|
| 960 Hz | 78.74° | 0.12545 mm | 0.00033° |
| 1920 Hz | 79.68° | 0.03195 mm | 0.00011° |

The frozen limits were 75°, 0.25 mm, and 5°, respectively, with peak
opening capped at 85°. Both cuts held exactly 0°. This is simulated
kinematic-bearing evidence only. The pivots are represented as
constraints, not as collision-resolved holes and pins. No marble,
entry contact, actual tray, fit with the complete assembly or return
has been shown here.

## Geometry and the integration veto

In the side view, the crank point C(q) lies on a 7 mm circle. Carriage
point S lies on a vertical line. The positive square root in
`geometry.mjs` sets its upper assembly branch from
`(S_y - C_y)^2 + (S_z - C_z)^2 = (18 mm)^2`. Differentiating gives a
conservative 5.102 mm minimum input travel per radian, a total 8.999 mm
stroke and 0.502 mm between minimum and nominal clear angles. The lane
projection clears the rod by 30 mm in X; this is not a full assembly
collision screen.

The crank cannot remain attached straight to the 205 mm tray. The next
fixture should put the rod on a separately guided, spring-return dock
follower with a hard travel stop. A broad moving tray pad depresses the
follower only inside the final part of the descent, then leaves it
behind as the tray rises. This introduces a new contact handoff that
must pass dry tests with an absent pad control; absent rod remains a
separate cut. Keep the frozen arrival and tray-support checks untouched
until handoff and clearance qualify. No virtual clamp of the tray motion.

## Reproduce

From the root (Node 24.24.0, lockfile Rapier 0.20.0):

```sh
node research/shared-toggle/lift-captive-link/probe.mjs > /tmp/umc-captive-link.json
(cd /tmp && sha256sum -c "$OLDPWD/research/shared-toggle/lift-captive-link/raw.sha256")
```
