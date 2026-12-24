# One sorter with completely free wiring; a color-traffic obstruction

Two complementary results: a complete bounded ideal-network screen, and a general exact counting theorem. Both preserve the primitive semantics and the distinction between completed and pending calls. Neither is a global impossibility theorem for one sorter or a stock VTech claim.

## 1. Remove the rendezvous skeleton

The frozen protocol (local commit `0ad48cf`) varies **every** outlet, including the joint barrel's discharge, in the one-sorter, one designated data lever, k additional levers model. No phase routing, read decoder, number of releases or restoration of auxiliary bits is imposed. Both fresh read-bit values and both fresh through-bit values must work for every admissible interleaving; if they do, the checker would close all reachable boundaries including pending helper progress.

| Extra levers | All wirings | Fail fresh S | Fail fresh T after S | Pass fresh both | Pass reuse |
|---:|---:|---:|---:|---:|---:|
| 0 | 7,776 | 7,486 | 290 | 0 | 0 |
| 1 | 823,543 | 793,712 | 29,831 | 0 | 0 |
| 2 | 134,217,728 | 129,479,360 | 4,738,368 | 0 | 0 |
| Total | 135,049,047 | 130,280,558 | 4,768,489 | 0 | 0 |

C++ exact full-state DFS. Repeated full states reject infinite allowed schedules; no finite traversal cutoff. Independently reconstructed Python BFS/topological elimination verifies every candidate for k=0,1, plus 8,192 fixed-seed k=2 cases. No fresh survivor exists to require reuse audit. In particular the former two-sorter result's failure mode (fresh success, reuse failure) is not this result.

A separate implementation (`extremal.cpp`) shows even **only the control-first admissible schedule** refutes all candidates. Run the control until it waits at B, then helper, with a joint release when both at B. It uses a separate finite-state loop, no DFS or search over interleavings. After both fresh S calls 300, 32,001, and 5,216,572 candidates respectively survive; after both fresh T calls, none. All three candidate spaces checked again. This strengthens the diagnostic explanation: failure is not only a delicate race between marbles. It is not a claim about arbitrary sizes of networks. Neither exhaustive implementation has been lifted to a full kernel proof of its candidate enumeration. The small zero/one phase obstructions for arbitrary numbers of sorters were already proved by `ControlPhase.lean` and `OnePhaseRoutes.lean`; the new search covers two auxiliaries and a free one-sorter topology.

## 2. A resource theorem independent of topology

With finite sites, let two trials A and B have the same aggregate external supply at every site (including initial contents). For any place v, let C_A(v), H_A(v) count control/helper departures. Let D_A=C_A+H_A, and analogous B. Each neutral part sends a prefix of its fixed departure sequence, whereas each sorter has two independent fixed outputs selected by material. The joint-release barrel is a neutral constant spout (two departures per release). Assume balanced per-site counts, including remaining inventory. Balanced snapshots are necessary for real histories, not sufficient for reachability.

Write `[x]^+=max(x,0)`. At any sorter, define its **color discordance**

```
d(v) = [C_A-C_B]^+ + [H_A-H_B]^+ - [D_A-D_B]^+
     = min([C_A-C_B]^+, [H_B-H_A]^+)
       + min([H_A-H_B]^+, [C_B-C_A]^+).
```

At material-neutral parts set d=0. This quantity is not simply traffic or a number of different colors: it is the amount of opposing changes in material traffic hidden by aggregate departure counts. Both materials moving in the same direction gives d=0, even if the total differs enormously. It is zero at a neutral site by definition because a neutral site responds only to its aggregate departure sequence.

**Theorem (kernel-checked).** At any chosen output, the positive difference between deliveries in A and B is at most

```
  sum_v [held_B(v)-held_A(v)]^+ + sum_sorters d(v).
```

Proof: the existing prefix inequality (`SingleSpout.prefix_bound`, `Balance.lean`) limits positive arrivals from each neutral row by positive departures. Each sorter is the sum of two constant spout rows, hence its positive arrivals are bounded by positive color departures, or aggregate departure excess plus d. Summing over sites and merging streams cannot increase positive differences. Conservation at each site bounds its positive departure excess by positive internal arrival excess plus positive held-inventory difference. Cancel the internal arrival excess. This requires no schedule bound, no specific topology, no finite-state assumption beyond finite sites and finite snapshots, and no physical claim. It strengthens the prior inventory-only bound by using the *difference* of holdings.

In repeated `(ST)^n` versus `(TS)^n` from data bit zero, the first trial emits n at read exit 0, the other emits none there; both have equal aggregate input counts. If both leave the same settled inventory, at least n units of opposing color traffic must be paid at the sorters. If only one sorter exists and the second leaves ≤H marbles, it must carry opposing changes of at least n-H, and each trial visits that sorter at least n-H times. This is necessary, not sufficient; it **does not exclude** larger one-sorter constructions, and the balanced model deliberately forgets ordering. The key new test for proposed optimizations is that reducing sorter count must move the discordance to the remaining sorters rather than make it disappear.

`ColorTraffic.lean` proves `local_bound`, `exit_excess_hold_diff`, `exit_excess`, `equal_stock_discord`, `repeated_discord`, exact `splitDiscord_eq_cross`, `single_sorter_cross` and `singleton_visit_budget`, importing the existing Balance proof. Lean 4.24.0, `warningAsError`, standard axioms propext, Quot.sound, Classical.choice only. None of the new results relies on numerical screening. `traffic_replay.py` uses the original actual incumbent local transition executor, counts each departure and independently verifies per-site balance and prefix delivery. For n=1,2,10,100,1000, X has zero discordance, L (n,−n) and R (−n,n) each contribute n, aggregate 2n, while target exit excess n. This illustrates why the first discriminator's purpose (separating the two histories for operation) differs from a read arm's material redistribution across operation orders. It is a replay of a known room, not a new universal construction.

## Reproduce

```sh
g++ -O3 -Wall -Wextra -Werror -std=c++17 search.cpp -o /tmp/umc-one-sorter
for k in 0 1 2; do /tmp/umc-one-sorter "$k"; done > /tmp/raw.txt
cmp /tmp/raw.txt raw-results.txt
python verify.py /tmp/umc-one-sorter --full > /tmp/independent.txt
cmp /tmp/independent.txt independent-results.txt
g++ -O3 -Wall -Wextra -Werror -std=c++17 extremal.cpp -o /tmp/umc-one-sorter-extremal
for k in 0 1 2; do /tmp/umc-one-sorter-extremal "$k"; done > /tmp/extremal.txt
cmp /tmp/extremal.txt extremal-results.txt
python traffic_replay.py > /tmp/traffic.txt
cmp /tmp/traffic.txt traffic-results.txt
mkdir -p /tmp/umc-color-traffic-lean
(cd ../../universality && lean -DwarningAsError=true -o /tmp/umc-color-traffic-lean/Balance.olean Balance.lean)
LEAN_PATH=/tmp/umc-color-traffic-lean lean -DwarningAsError=true ColorTraffic.lean
```
