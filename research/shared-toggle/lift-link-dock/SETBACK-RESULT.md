# A 0.15 mm upstream seat setback passes the empty dock contract

The only intervention is the two seat faces. Both assemblies start at
0.04 rad, have the same return and link, and face the same pad test.
The modified seats still support the declared static closing load
before the hinge backup; statically the seat cuts carry zero impulse
and the gate reaches its backup angle at both rates.

| Rate | Loaded angle with seat | Incremental seat reaction | Worst away-stroke, original → setback | Min hold opening | Max bearing error | Max pad overlap |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 960 Hz | 0.944° | 10.586 mN | 0.27992 → 0.21397 mm | 78.992° | 0.227 mm | 0.199 mm |
| 1920 Hz | 0.944° | 10.590 mN | 0.27630 → 0.21071 mm | 79.128° | 0.110 mm | 0.186 mm |

At both rates, the seat reaction provides an incremental
lever-screen moment of about 0.1164 mN·m (limit ≥0.0534). The modified
closed angle clears the 0.25° guard. All six solid/pad/rod dry cases
pass; both matched original solids still fail away-stroke. The
modified intact peaks retain only 0.036–0.039 mm of stroke margin.
This is a fixed-pose simulation, not a tolerance or manufacturing
envelope. No impact, actual sphere, right to infer a complete load
path, or integrated lift operation was demonstrated.

Next audit the actual archived track, tray floor, side rails and
new swinging blade/side linkage for static and swept interference.
Match the archived physical feed and schedule; document every added
or moved collider. Do not infer seating direction from positive
scalar impulse. Once the combined layout is clear, the frozen
four-arrival experiment must show the same ball contacting the
actual blade, crossing on real pad drive and being held by the
tray, with causal cuts. Moving a supported tray upward is not a
top discharge or a closed cycle.

From the repository root:
```sh
cd research/shared-toggle/lift-link-dock
node probe.mjs --setback-sweep > /tmp/umc-link-setback.json
sha256sum -c setback.sha256
node check-setback.mjs /tmp/umc-link-setback.json
```
