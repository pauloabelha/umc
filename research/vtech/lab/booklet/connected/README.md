# DECJZ in two Shared Bits

[Open the experiment](https://umc-rust.vercel.app/research/vtech/lab/booklet/index.html?lesson=direct-decjz&layer=physics) · [Wiring](contract.mjs) · [Measurements](physics.jsonl.gz) · [Ideal proof](../audit/README.md)

The [current wheel and collector measurements](../discharge/README.md) supersede the physics timings and stress results on this page. The original profile and its failures remain available for comparison.

Choose **00**, **Prepare**, then **Run**. Try **Max**. Follow C as the low bit flips and then the high bit flips. The register briefly reads 11. Watch each helper restore its own bit. The Zero outlet fires before the second helper is home. Wait for **Ready** and repeat without preparing again.

## What survives the merge

R0 is the low bit and R1 is the high bit. Each Shared Bit contains its own M-18, three M-08 rockers, three M-56 assemblies, three collecting merges and two passive Ys. Each has its own B. The same C enters every room required by a request.

At the merge before D, Branch supplies C and Blind supplies B. The inlet history disappears. The material of the sphere that actually flips D carries the distinction through the merge. The separator at the selected outlet sends C out by the new bit, or sends B back to the barrel. On Blind, C takes a separate path through the two barrel discharges and the C phase rocker. H controls the paired helper return. Both phase rockers must settle at 1.

The [builder](../library/physical-plan.mjs) takes the existing lesson component. [Binding](contract.mjs) scopes the two installations, checks the boundary names, matches mechanical sockets and expands the parent's five internal wires. The public inlet maps to R0.S. The junction outlet maps to Decremented and R1.Lexit to Zero.

| From | To | Rise or fall | Wheels |
| --- | --- | ---: | ---: |
| R0.0 | Y left | −20 mm | 0 |
| R1.0 | Y right | −20 mm | 0 |
| R0.1 | R1.S | +296 mm | 2 |
| R1.1 | R0.L | +883 mm | 5 |
| R0.Lexit | R1.L | +574 mm | 4 |

Each wheel gains 180 mm in this [three-level design](../compact/wheel.mjs). A passive ramp and bevel spend the excess head. The two rooms each contain [eight return wheels](../joint-room/README.md), making **27 powered wheels**. This count applies to the installed sockets. Other placements could need fewer wheels.

## Results before the guide revision

The [semantic session](semantic.mjs) retained the two Bs across eight requests from each starting word. All 32 calls passed. [Independent cuts](test-contract.mjs) exercised 200 reachable wires of the installed register. Six additional wires on the other helper branch were exercised in the installed room in isolation. [Raw semantic events](semantic.jsonl.gz) include identities and round numbers.

[Physics](board.mjs) advances one Rapier world at 960 steps per simulated second. It adds the two residents once, admits one C per request and removes an outgoing sphere only when it crosses a public terminal or the whole world is disposed. Placing a room also places its magnetic samples. The shafts advance continuously across calls. A [separate comparison](comparison.mjs) runs after observation. It checks every instrumented outlet in order for each sphere, the word, both phases, both residents and the exit. A failed observation locks further admissions.

| Start BA | Observed words after consecutive calls | Exits | Final ready time |
| --- | --- | --- | ---: |
| 00 | 00, 00 | Zero, Zero | 341790 ticks |
| 01 | 00, 00, 00 | Decremented, Zero, Zero | 345661 ticks |
| 10 | 01, 00, 00, 00 | Decremented twice, Zero twice | 364818 ticks |
| 11 | 10, 01, 00, 00, 00 | Decremented three times, Zero twice | 368629 ticks |

**14/14 requests passed** with one preload per row. In the eight nominal repairs C crossed Zero after 149.29–150.71 s and the board became ready after 176.04–178.29 s. These are simulated durations from admission. Initial preparation takes another 1.5 s. The first zero from 00 had 86 recorded crossings. In every completed repair each helper crossed its own barrel inlet twice, with no exchange of residents.

An independent run from 00 completed **four successive Zero requests** in 682885 ticks including preparation. No rotor was rephased. The same two helper identities were present at each ready boundary. The [93-world archive](physics.jsonl.gz) includes this sequence, the design screen, disconnections and failed stress cases.

## Broken connections

Each of the 35 new transport leaves was removed physically, including the common outlet Y from each side. The probes stayed in place. **36/36 removals failed**. In 33 worlds a sphere escaped. Without the last straight before R1.S, C found Zero but left 10 in memory and H unrestored. Without the cross rail or the following bend from R0.Lexit, C reached Decremented in error. The [verifier](verify.mjs) separately rejects every single missing crossing from a good zero trace. Those mutations test the observer. They do not count as physical cuts.

The cut campaign concerns the new connections between rooms. The [room study](../joint-room/README.md) covers the earlier return banks. Removal of every internal surface of both revised rooms remains untested.

## Limits of the experiment

The [protocol](protocol.md) records the design sequence, including unsuccessful changes to the tray, rail and neck. The final board uses the [revised separator and effective counterweight](../separation/README.md), the original collector aperture and the original tray profile. The last bend into R0.L has a 135 mm radius. Zero passed on the 120, 125, 130, 135 and 140 mm bends. It failed at 90, 105 and 150 mm. The lead-length variants at 800 and 860 mm have surface intersections and cannot qualify a placement.

**The shifted release is still a counterexample.** Seven of eight requests passed in four independent two-call runs with varied release and shaft alignment. From 01 with a −1 mm displacement and a −0.25 s shift, the decrement succeeded, then C circulated in the first phase wheel during the next request. That zero timed out with 10 retained and no exit. Each change alone passed the two-call test. The centred −0.125 s and +0.25 s checks passed too. These data do not establish unrestricted reliability.

The mounted contact surfaces span about 2.491 × 4.968 × 1.210 m in width × depth × height. The [static screen](test-geometry.mjs) checks the links against both rooms, each other and their adjacent pieces. The rooms have separate internal screens. It cannot certify swept clearances, the visible housing, supports or manufacturability. The long ramps, junction, collars and wheel geometry are experiment designs. Measure the actual connector frames, chutes, tray balance and dwell, field strength, shafts and pocket clearance. The fixed separator joint still needs relief or measurement. No stock hardware qualification or new Lean theorem is implied.

## Reproduction

Use the repository's locked dependencies and Node 24. From this directory, the following checks read the archived measurements or create fresh outputs.

```sh
node test-contract.mjs | cmp - <(gzip -dc semantic.jsonl.gz)
node test-display.mjs
node test-geometry.mjs
node neck-test.mjs
node verify.mjs
node trial.mjs '{"word":3,"count":5}'
bash ../discharge/earlier.sh connected/verify.mjs --replay series
bash ../discharge/earlier.sh connected/verify.mjs --replay
```

The last two commands integrate the entire trajectory again. The full campaign takes substantially longer than checking the receipts. [Each row](campaign.mjs) specifies the setup. Position and linear velocity are in SI units. Spin is in radians per second. The offset parameter is in 40 mm cells and delay is in seconds. The two [isolated neck studies](neck-assay.jsonl.gz) use measured inlet conditions in fresh worlds. Run `node neck-assay.mjs neck-assay.jsonl.gz` and repeat with `--merge2` to check the effect of retaining the sending lip. These fixtures are separate from the live simulator.

The [browser trace](browser.txt) comes from [the DECJZ page check](../test-decjz-browser.mjs) on a local production build. At 390 px and 1440 px, both VTech layers showed all 125 installed parts in the initial frame. The checks exercise the controls, follow, focus and fit, plus repeated requests. The mobile physics sequence was 00 → 00 → 00. The desktop sequence was 11 → 10 → 01. The final column gives rendered pixel and margin observations, which can vary by renderer. The preceding number is the cumulative round count in semantics or cumulative simulated seconds in physics.
