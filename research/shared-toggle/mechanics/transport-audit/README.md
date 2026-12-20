# Physical transport audit, not writer integration

Using existing `closed-loop` and CPU at scale 1, the stock repository
script completed two physical laps at 10.8333 s. This is a **stock-style
simulation**, not a verified VTech replica. Contact logging in a copy of
the identical backend records three onset events with elevator/rotor and
18 overall solver-contact onsets, with no behavior edits or new state
feedback. The native physical integrator prescribes the rotor's
kinematic pose each tick as a function of time; the dynamic marble
moves through gravity and contacts. The kinematic drive is the
modeled external power source. Nominal ferry period is 8 s, angular
speed magnitude 0.7854 rad/s; the 60 mm rise supplies about 2.94 mJ
gravitational potential per rise of the simulated 5 g marble, not input
motor energy or measured efficiency.

Ferry inlet dock frame: port (0,0,0), inward travel +x, returned COM
height 11.48 mm, lateral z≈−19.0 mm, vx≈0.805–0.818 m/s, vy≈+0.195–0.206
m/s, vz≈−0.040 m/s. The outlet port is (180,60,0) mm; crossing COM
y≈71.10 mm, speed 0.384–0.385 m/s. These are two observed trials
at a single scale and drive, not allowable tolerance limits.

The four successfully released centered/offset samples from the
**isolated preloaded** writer (`../pocket-clearance/diagnosis.json.gz`,
1920 Hz) cross its observation plane near x=±52.8 mm, y≈−58 mm, z≈+31.6 mm.
Finite-difference speed is 0.549–0.562 m/s, mostly downward
(.526–.542 m/s), with axial vz=+.146–.156 m/s and |vx|≤.013 m/s.
Against the default co-origin model, the two COM elevations differ
about 69–70 mm and the dominant velocity is orthogonal to the ferry
entrance. Since frames are independently located, packaging may
translate the elevation gap; it cannot assume the writer's present
event threshold is a qualified +x receiving track. The loop sphere is
22 mm diameter / 5 g and the isolated writer 18 mm / 3.05 g. A funnel,
mounting translation or bend needs explicit interface tests with the
declared ball and velocity envelope; currently there is no docking proof.

A single inlet/rotor/outlet is transport, not caller storage. A merge
before the lift discards caller track identity absent a separately
recorded state; keep independent physical lanes/lifts or represent and
test preserved caller identity after the lifted transport. No existing
writer result may be promoted into a full loop or an abstract lift.

Reproduce from UMC checkout root (set `D` to this audit folder):
```sh
node scripts/test-physical-assemblies.js --component=closed-loop --mode=cpu --laps=2 --report="$D/stock-script.json"
W=$(mktemp -d)
cp -r src package.json "$W/"
ln -s "$PWD/node_modules" "$W/node_modules"
cp "$D/contact-probe.mjs" "$W/"
python "$D/instrument.py" "$W"
node "$W/contact-probe.mjs" > observed.json
```
