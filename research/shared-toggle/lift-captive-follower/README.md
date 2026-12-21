# Better leverage did not make the fork captive

This isolated Rapier bench separates geometric leverage from actual contact.
Phasing the crank −40° yields a 5.362 mm minimum vertical torque arm and
0.484 mm input travel between 75° and 80°, compared with 1.216 mm at hold
and a 0.132 mm margin for the rejected flat pad. The geometric Z edge
margin is 0.600 mm. These are analytic numbers, not collision evidence.

| Start and rate | Minimum held opening | Worst signed gap during hold | Pins retained during hold | Result |
|---|---:|---:|---|---|
| Raised, 960 Hz | 40.47° | −0.649 mm | No | Fail |
| Raised, 1920 Hz | −0.11° | −1.203 mm | No | Fail |
| Preassembled, 960 Hz | 0.05° | +3.991 mm | No | Fail |
| Preassembled, 1920 Hz | 41.16° | −0.849 mm | No | Fail |

All four sensor cuts stayed near closed (less than 0.12°), with zero
reported contact impulse. The raised geometry starts outside its fork.
The preassembled fixture removes that geometrical defect but both solids
lose retention before hold. First sampled loss at 0.85/0.90 s came with
about 1.93/1.89 mm of signed overlap, far above the 0.25 mm cap. Neither
case loses the lateral edge margin during hold. The preassembled cases
reached roughly 46°/53° at their peak and reset, which cannot substitute
for a qualified held opening. These results do not identify a unique
solver cause or show that a real pin slips through solid material.

Next: don't put this fork on the tray or adjust rates. Test a genuinely
different transmission: a constrained passive linkage with captured
pivots and achievable dock travel; preserve a force-path cut by removing
a connecting link, with the same gates. Check the actual unloaded stroke
budget and continuous envelope first. No software coupling from semantic
state, no presumed true opening, no full lift or stock-kit evidence.

## Reproduce

Node 24.24.0 and repository locked Rapier. From this directory:

```sh
node probe.mjs > /tmp/umc-captive-open-repro.json
node probe.mjs --mounted > /tmp/umc-captive-mounted-repro.json
(cd /tmp && sha256sum -c "$OLDPWD/raw.sha256")
```

The raised and preassembled protocols are separate because the second was
proposed after the first result. Both are dry diagnostic tests.
