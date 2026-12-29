# When the second marble jams

[DECJZ](../connected/README.md) · [Wiring](../connected/contract.mjs) · [Wheel](../../../../../src/components/ferry.js) · [Experiment plan](protocol.md) · [Ideal semantics](../audit/README.md)

**Candidate simulation.** The revised wheel clears the original jam. A separate downstream error still prevents a reliable physical DECJZ claim. The ideal proof and Gate 1A are unchanged.

## From a jam to a component test

Start at 01. Preload the two B marbles once. Release C at −1 mm with a −0.25 s drive offset, twice. The first request decrements. On the second, the earlier implementation crossed R0/merge0.out at tick 57836 and then went 50 s without a crossing. The [trajectory](jam.json.gz) agrees with the [old board log](../connected/physics.jsonl.gz). Its samples are tick, shaft coordinates, rotor coordinates and radial distance, all lengths in mm.

The sphere entered only partway. The motion-side guide and moving pocket pinched it. The solver let the centre enter the spoke region, inside the 135 mm ring. This is a failure of the model. Real plastic could stall, flex or eject the ball. The common eight-pocket wheel now ends just that side wall earlier. The opposing guide, mating end, floor, pocket geometry, speed, motor and ports stay fixed. The axial distance from the rotor face to the nearest wall corner is 10 mm on the three-level wheel and stays at its historical value on the short wheel. The short mounting still needs a clearance check at the original opposite wall and floor.

The [bench](bench.mjs) uses the measured position, velocity, spin and drive phase only as initial conditions. In the original wheel the maximum distance to a pocket axis reached 79 mm with no exit. In the revision the sphere crossed the outlet in 3363 ticks (3.50 s). With the motor stopped it stayed down.

| Physical check | Observation |
| --- | --- |
| Seven gaps from 4 to 16 mm × four shaft phases × three offsets × both masses | 168/168 exited |
| Held-out phases × ±0.5 mm × ±5% speed × B and C | 32/32 exited |
| Four consecutive passages B C C B per drive, varying solver rate, pitch, phase and friction | 144/144 exited |
| Remove motor, retainer, intake floor or outlet floor | 24/24 prevented success |

Every successful [isolated ascent](wheel.jsonl.gz) stayed in one bore through the shaft crossing. The largest centre error was 6.014 mm. Nominal radial play is 5.2 mm. The 6.2 mm rejection threshold includes polygon and solver error. The interval belongs to this fixture. An 18 mm gap allowed escapes on other feeds.

## A limit on reuse

The [short-wheel study](short.jsonl.gz) retained all four counter starts for four laps at each of 11, 12 and 13 mm. The same 12 mm candidate passed all 32 CPU logic cases for three laps but stalled on the seven-instruction lattice. After instruction 28 the registers were 8 and 4. The marble stopped on i1. The 45 s timeout expired at 463.77 s. We therefore retained the original 60 mm wheel across all installations and checked equality of its physical bodies against the parent commit. The 51-instruction trace through overflow then matched the parent byte for byte, including the final time of 773.6573 s.

[Installed circuits](reuse.jsonl.gz) completed 62 laps across Loop, one-bit, six-wheel reference and counter, and 32 calls across the 8-, 19- and 58-wheel Shared Bit layouts. These include the same hardware at some of the same settings. Do not add the totals as independent trials. [Pilot rooms](reuse-pilots.jsonl.gz) and [board pilots](pilots.jsonl.gz) preserve unsuccessful settings.

## Why the collector matters

Relieving the guide changes the approach to M-03 above the M-18 barrel. Some untapered arrivals missed the tray. The eight-wheel installation and both copies in DECJZ now use [one factory](../joint-room/bank.mjs). The 19-wheel mounting uses the same [passive lip](../m18/feed.mjs) at its own position. The last 10 mm narrow only transversely. A 19 mm vertex radius gives 35.11 mm between the transverse flats. The manual establishes the collector shape, while its dimensions, dual input and lip remain estimates.

The [crossed grid](grid.jsonl.gz) varies the octagonal lip radius and the effective tray balance. Every cell sees the same 28 [diagnostic arrivals](arrivals.jsonl.gz) and 12 additional distinct inlet states from already inspected runs. Each assay starts with a fresh resident B. The two panels passed 498/504 and 208/216. These are deterministic fixture results. The second panel checks transfer to new inlet vectors and is not a blind board test.

| Balance | 18.5 mm | 19 mm | 19.5 mm | 20 mm | 20.5 mm | 21 mm |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 5.0 g | 39 | 39 | 40 | 40 | 40 | 39 |
| 5.2 g | 37 | 39 | 40 | 38 | 40 | 40 |
| 5.4 g | 36 | 39 | 40 | 40 | 40 | 40 |

[Fine probes](refine.jsonl.gz) reused only the ten arrivals with any failure. At 5.2 g, 18.75, 19.25, 20.25 and 20.75 mm passed 7, 10, 10 and 10 respectively. No settings were chosen from these probes.

**Both perfect columns failed the retained test.** At 19.5 mm the third Zero lost a sphere, and the fourth call from 11 failed to restore phase. At 20.5 mm on the third Zero, R1 discharged C at tick 479436. B reached the collector only at 485321, 6.13 s later. The isolated test with B already waiting cannot detect this failure. Both alternatives passed 16/16 calls in the eight-wheel room and failed in the [19-wheel room](other-rooms.jsonl.gz). At 19.5 mm C took S1.control directly. At 20.5 mm B failed to stay in the tray. See [the complete comparisons](comparison.jsonl.gz).

The [return experiment](dwell.jsonl.gz) changes the inlet condition. Admit C to the empty tray first, then B at its measured delay. Using both rooms over the first three repairs at each radius gives twelve input pairs. At 19 mm all six pairs passed all three balances. At 20.5 mm five pairs passed all three balances. On the sixth, C departed after 814, 919 and 921 ticks respectively, with B due at tick 6824. The earlier failure persists even in a fresh empty fixture without the previous tray motion. This test isolates the delay with the observed incoming states. It cannot attribute the error to lip shape alone.

## Installed DECJZ at 19 mm and 5.2 g

One Rapier world per row, 960 ticks/s. No state reset between requests. The [comparator](../connected/comparison.mjs) checks sampled ports in order per marble, both identities, phase, exit, memory and readiness after simulation. The [raw board log](board.jsonl.gz) includes failed runs and cuts.

| Start BA | Words after requests | Decremented | Zero | Final ready tick including preload |
| --- | --- | ---: | ---: | ---: |
| 00 | 00, 00 | 0 | 2 | 341919 |
| 01 | 00, 00, 00 | 1 | 2 | 344662 |
| 10 | 01, 00, 00, 00 | 2 | 2 | 364876 |
| 11 | 10, 01, 00, 00, 00 | 3 | 2 | 370611 |

In these eight repairs C crossed Zero after 149.16–151.79 s. Readiness took 175.99–179.34 s. The [eight-call extension](extended.jsonl.gz) reached Zero eight times with the same two helpers. The first four results match the shorter endurance run exactly through tick 683523. The eighth finished ready at tick 1364245. Its prefix also repeats the first row.

The original campaign passed 14/14 nominal, 4/4 endurance, 8/8 paired position and timing challenges and 7/8 single-factor calls. The old and revised totals are both 33/34. Their failures differ. The original wheel jam is gone. A centred release from 01 at −0.25 s now fails on the second call. C crossed R0/merge3.out at tick 54150, then R0/S0.helper at 55040. It eventually reached Zero with 00. The extra crossing invalidates the operation. The same inlet state escaped the isolated collector. All 36 transport removals and removal of R0/P-lift1 prevented completion as required.

Two additional signed pairs at ±0.5 mm with ±0.1875 s from 01 passed four calls with the selected setting and four with 20.5 mm. Neither result changes the original denominator.

### Signed position and drive check

From 01, issue two requests with the same release on both. The table gives the second result. All nine first requests decremented. Five pairs reuse the campaign above. The [four missing pairs](signed.jsonl.gz) were run once on both the old and frozen assemblies.

| Release | −0.25 s | 0 s | +0.25 s |
| --- | --- | --- | --- |
| −1 mm | Pass | Pass | Pass |
| Centred | Extra S0.helper | Pass | Pass |
| +1 mm | Extra merge3.out | Pass | Pass |

On the revised assembly 16/18 requests passed. At +1 mm C crossed R0/merge3.out twice, at ticks 54146 and 54415. Both failed requests returned the expected Zero and word 00. The control implementation passed 17/18 and jammed at −1 mm with −0.25 s. This is a regression in correct complete paths, despite the wheel fix. The booklet presents this profile as an experimental simulation. Page 60 includes both failed paths.

## Reproduction

Use Node 24 and the locked packages. From the booklet directory run the following commands. The historical control needs the parent commit available locally.

```sh
bash discharge/earlier.sh discharge/diagnose.mjs | cmp - <(gzip -dc discharge/jam.json.gz)
node discharge/test-wheel.mjs --replay
node discharge/short.mjs --replay
node discharge/reuse.mjs --pilots
node discharge/reuse.mjs --replay
node discharge/reuse.mjs --compare
bash discharge/grid.sh | cmp - <(gzip -dc discharge/grid.jsonl.gz)
node connected/neck-assay.mjs --merge2 --refine discharge/grid.jsonl.gz | cmp - <(gzip -dc discharge/refine.jsonl.gz)
node discharge/verify.mjs
node discharge/verify.mjs --replay validation
node discharge/verify.mjs --replay
node discharge/verify.mjs --compare
node discharge/dwell.mjs --replay
```

Run the seven-instruction comparison from the repository root with `node scripts/test-physical-assemblies.js --mode=cpu --component=seven-instruction-lattice --report=/tmp/machine.json`. To reproduce the rejected case in a scratch checkout, supply `clearance: 0.012` in the call to `ferry` in [physical-machine.js](../../../../../src/machine/physical-machine.js). The [machine results](machine.json.gz) keep the catalog verdicts and instruction traces for both settings.

The regular booklet checks compare archived observations to fresh semantic executions and run live controls. Full replay is expensive. For a single world use `node connected/trial.mjs '{"word":1,"count":2,"offset":0,"delay":-0.25}'`. Offsets are in 40 mm cells. Times are simulated. The [browser checks](browser.txt) used local production assets. At 390 and 1440 px the DECJZ tests framed 125 parts and ran two requests each. The Shared Bit check framed 45 parts and ran 12 physical and eight semantic requests.

To qualify hardware, measure wheel pitch and intake clearances, shaft compliance and speed under load, marble size, mass and surface friction, M-03 throat and position relative to M-18, single-marble tray dwell and travel stops, receiver clearances, magnetic response, connectors and supports. The custom Ys, long tracks and unmeasured mountings remain open. The next bench measurement is the tray’s minimum retention time for either mass after a real discharge.
