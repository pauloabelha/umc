# Isolated pin–pad contact is not robust enough to advance

The experiment removes all supports and the lift, but retains a passive
hinge and spring driven by actual contact. Under the solver default, the
off-center pin holds around 21.5°, and the centered pin around 45.2°,
with roughly 4.32 and 1.92 mm of penetration respectively. The balanced
pair does not match the centered case consistently: it holds 43.5° at
960 Hz and only 31.9° at 1920 Hz. Off-axis loading may contribute;
the remaining centered failure rules it out as the only cause.

The contact frequency probe yields 2/24 solid passes, both at 480 Hz
contact frequency, but they are **different layouts at different
timesteps**: paired at 960 and centered at 1920. Both retain their
negative controls. The paired case at 1920 fails twice over: its worst
hold angle is below 75° and its overlap exceeds 2.6 mm. All 24 pad cuts
stay closed. No layout qualifies across both resolutions. Do not select
a numerical frequency per layout to infer a mechanical effect.

Replay on Node 24.24.0 with the lockfile Rapier 0.20.0:

```sh
d="$PWD/research/shared-toggle/lift-pin-contact"
node "$d/probe.mjs" > /tmp/umc-contact-isolated-repeat.json
node "$d/frequency.mjs" > /tmp/umc-contact-frequency-repeat.json
(cd /tmp && sha256sum -c "$d/raw.sha256")
```

Both raw streams reproduced exactly (12 + 48 cases; the 48-case stream
includes the 12 default repeats). Next, prefer a captive follower or
shaped cam whose contact normal and transmission angle can be checked
along its full geometric stroke, then run the same pass/cut comparison.
No change to simulator defaults or acceptance criteria, and no loaded,
closed-loop, hardware or stock claim.
