# M-56: dimensionless rail-profile screen (24 Dec 2026)

Read the Constitution and the main VTech evidence register first. This is a bounded **pre-handoff** collision screen; none of these trials is a demonstrated stock component, complete sorting operation, or functional circuit.

## What the image actually constrains

The [official 5716 manual page 3](https://www.vtechkids.com/assets/data/products/%7B177B35F1-9A16-8112-E063-0A7104678112%7D/manuals/571600_Constuction_Plans.pdf#page=3), printed 02, depicts both material trajectories. [Page 21](https://www.vtechkids.com/assets/data/products/%7B177B35F1-9A16-8112-E063-0A7104678112%7D/manuals/571600_Constuction_Plans.pdf#page=21) places the supports three cells apart and specifies a T-17 catch. See `results/m56-digitized-profile.json` for the manually marked points (±2 px), screenshot hash, page URLs, and coordinate method. The manufacturer drawing is not calibrated CAD. Normalizing using the three-cell span gives a candidate magnet clear span **about 1.75 cells, not 3**, slope 0.322 and marble diameter 0.545 cells. The prior proxy's magnetic strip occupied all three cells. The lower edge of the drawn rail ends slightly below the receiving track's top. To roll above this track a marble coming along the underside must reorient its motion and gain approximately half a cell of center height. The receiving-block internal guide is **not shown** in the schematic. This is a geometric handoff problem, not something an abstract sort command solves. The actual B-block configuration and T-17 need separate measured or independently evidenced shapes.

## Frozen screening protocol

Replace only the rough field/rail model with a straight finite strip of the digitized candidate length and inclination, using an uncertain width/thickness. Near-post entry is deliberately bypassed as an experimental boundary condition: each ball starts tangent just under the strip, near its first end, with specified along-strip speed and offset. This does not claim real pickup works. Model the static field by the negative gradient of a sum of 24 Gaussian wells at points along the rail; magnitude and range are uncalibrated. Plastic has zero response. The only dynamics are gravity, Rapier rigid-body collisions and this static material-dependent force (no sensing, teleportation, gates, path steering, or velocity changes). SI pitch .04m and masses are provisional solver values. The near-contact metric is positional proximity, not a solver force receipt. Screen for crossing the far end without prior fall, within 0.15 cells of the nominal tangent underside, inside the width and with positive tangential velocity. Drops and far crossings after falling are failures for metal, regardless of horizontal travel. Never count a far-region crossing alone as capture. Radius, full slope, endpoints, field grid and acceptance predicate are in the code.

`m56-finite-strip.mjs` runs 240 trials: both materials, 5 field strengths including zero, 3 ranges, 4 speeds, 2 lateral offsets. Results:

- 50/120 metal passes the **underside boundary envelope**; 0/120 ordinary passes.
- Six strength/range pairs passed all eight tested speed/offset combinations for metal: (3,.60), (6,.30), (6,.60), (12,.30), (12,.60), (24,.30). These are arbitrary solver parameters, NOT magnetic measurements.
- With strength zero, 0 metal passes. 184 runs cross the far plane without meeting the envelope. This is why a region event is insufficient.
- Ordinary drop locations along the candidate strip span range 0.413–1.565 cells (center falling more than .45 cells away from tangent). Catch geometry still absent.

`m56-mixed-strip.mjs` reuses the six surviving parameter pairs and tests new speeds .25/.75 m/s, alternating lateral offsets ±.08 cells, feed gaps .15/.35/.75s, three three-marble orders: M/O/M, O/M/O, M/M/M. Both materials and all three independent marble instances share the same physical world, including mutual collisions. Nothing is removed on an exit; invalid overlap on injection is a rejection and not retried. Entire sequence passes only if all metal satisfy the same boundary envelope and all ordinary fall before span end.

- 76/108 sequences pass that limited test, 32 fail including 10 invalid injection overlaps. 171 metal reach the qualified boundary envelope; none of the ordinary do.
- The (3,.60), (6,.30), (12,.30) pairs each pass all 18 mixed sequences in this idealized strip experiment. Other survivors fail throughput, a useful warning against treating single runs as reusable behavior.

These are conditional numerical witnesses for a *post-pickup strip*, never a model of the full M-56. The entry/exit structure is missing, ordinary catch was not simulated, the field is unmeasured, and exact toy scale is unknown. No repeated cycle or stock qualification follows.

## Reproduce

```sh
node research/vtech/src/m56-finite-strip.mjs > /tmp/m56-finite-strip.json
node research/vtech/src/m56-mixed-strip.mjs > /tmp/m56-mixed-strip.json
```

Exact full trace files are compressed losslessly under `results/`; all failed and invalid trials are included. `results/m56-finite-strip-summary.json` is locally reconstructible from the full file by removing trace samples and counting outcomes; the full file is authoritative.

Next: reconstruct the actual B01/B02/B05 entry and receiving connectors from assembly images. Prove the near post can deliver admissible speed/orientation, the far post can physically catch and raise the metal ball to its rail, and T17 catches the drop throughout that envelope. Do not add a custom guide while calling it an unmodified VTech assembly. The first physical measurements/photos should specifically target the receiving post and magnetic end profile, not just the overall toy footprint.
