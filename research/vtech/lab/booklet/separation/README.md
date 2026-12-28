# The Shared Bit separator

At X, normal marble B must fall into the curved receiver and magnetic marble C must reach the far receiver. In [two earlier runs](../joint-room/README.md) B left the barrel at about 0.50 m/s and +5.6 mm lateral offset, then reached the far outlet. The old outside rim left a path across the top of the bend.

The [candidate](../joint-room/bank.mjs) raises two outside wall segments of that bend from 9.2 to 16 mm. The [installer](../shared-physics/sorter.mjs) grows the same fixed wall solids along their local normals. Neither the field nor either port moves. A second failure needed a separate change. With the original 5 g tray balance, returning C could tip the barrel before B arrived. The selected M-18 balance is 5.2 g, or 2.6 times the mass of B. C weighs 4 g.

## Try the complete room

In Shared Bit, start at 0. Place one B, then send a C to **S, S, L, L**, waiting for readiness after each drop. The observed exits are **1, 0, Lexit, Lexit**. On the last request B goes through X.helper twice and returns to the tray. D is back at 0. Repeating L seven times from a fresh setup also succeeds from either pose.

The [37 room records](rooms.jsonl.gz) use one world per word and one resident B throughout that word. The [checker](verify.mjs) compares each successful operation with the installed leaves' transitions, separately for B and C. It checks exits, phase levers, D, residence, readiness and time. Tick rate is 960 Hz.

| Test | Complete words |
| --- | ---: |
| Original failures, SSLL and seven L from 0 | 0/2 |
| Pilot, seven L from 0 at 14 mm and 5 g | 1/1 |
| SSLL and seven L from both poses at 16 mm across 5.0, 5.2, 5.4 g | 11/12 |
| LLSS from both poses across 14, 16, 18 mm and all three masses | 17/18 |
| Held out SLLSLSS and LSSLLSL from both poses at 16 mm and 5.2 g | 4/4 |

The selected profile completed 58 requests in 10 words. The 36 Blind requests took 65.103–68.347 simulated seconds each. The 22 Branch requests took 1.300–1.327 seconds. The 5.2 and 5.4 g balances completed all 12 LLSS grid runs. The two failures after raising the rim share the same LL prefix from 0 at 5 g and 16 mm. C left without B and H stayed at 0. The results cover finite sequences on this fixture. DECJZ has additional feeds and its own tests.

## Isolate the bend

The [screen](screen.mjs) starts pairs at archived barrel outlet crossings, including velocity, spin and time between arrivals. Only this isolated test imposes boundary conditions. The complete room starts upstream of the barrel and simulates the returns. See the [protocol](protocol.md) and [241 records](screen.jsonl).

* Four incident pairs, five choices of wall segments and six heights give 120 trials. The old wall misroutes B in two of four pairs. Segments 1 and 2 together pass all four at every height from 12 through 20 mm in 2 mm steps. At the 16 mm midpoint a 21.6 mm sphere has at least 4.709 mm extra clearance below the strip.
* The selected rim passes all 93 other distinct recorded pairs and 16 perturbations of the two failures. Vary B's forward speed by ±5% and move it up to 1 mm inward. Outward perturbations would start inside the discharge wall.
* Removing the strip, lower catch or far receiver separately breaks all 12 attempted passages. The first positive contact impulses and observed crossings are recorded separately. Contact with a receiver alone does not determine an exit.

## Reproduce

Run from this directory with repository dependencies and Node 24. The last two commands recompute physics. For the full room archive omit the indices.

```sh
node test-sorter.mjs
node verify.mjs
node verify.mjs --screen
node verify.mjs --replay 0 1 7 8 9 10
```

Room indices start at zero. Rows 0 and 1 must match [old records](../joint-room/physics.jsonl.gz) 146 and 162 exactly. Rows 7–10 run the corrected profile. In isolated records, `source` identifies the old row and first discharge tick. Time in `contact` and `out` is relative to that pair's first admission. Positions are in 40 mm cells.

## Stock qualification remains open

The [manual-derived models](../../m56/catalog.mjs) locate T-17, B-01 and the magnetic strip, but do not supply the rim section, magnetic force curve or loaded tray torque. The fixed receiver is a compound solid. A [box intersection test](clearance.mjs) finds 0.47 mm overlap with the B-01 floor in the original model and an additional 0.55 mm overlap with its side rail in the taller model. Separate unmodified parts cannot be qualified from those shapes. Measure the joint, wall section, magnetic pickup, friction, ball dimensions and balance, then repeat the trials on measured geometry.
