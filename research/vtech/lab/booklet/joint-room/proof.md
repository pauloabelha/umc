# When may two returns share a bank?

One normal marble **B** lives in the room. Admit one control marble **C** at Branch or Blind only when B is back in the tray and both phase rockers are reset.

| Return outlets | Why sharing works or fails |
|---|---|
| S0.helper and S1.helper | Both carry B. Each passage through D selects exactly one of the two outlets. |
| C.return and H.return | C must finish the first return before the second mixed pair can leave the barrel. Only that second release can send B to H.return. |
| C.return and either sorter helper | Blind can put both marbles in flight at once. Combining these would need a new argument for queuing, capacity or enforced timing. |

[SharedReturns.lean](SharedReturns.lean) checks all productive interleavings for both stored poses and both requests. Each position belongs to one identified marble. A trip is occupied continuously from selection of a return until arrival in the barrel. A step is a local contact, joint discharge or completion of such a trip. Passive links have no clock. Both marbles may advance in any order.

* `rearm` certifies every schedule reaches the correct exit, opposite D pose, both phase poses restored and B back in the tray. The check explores up to 15 steps and rejects truncated runs.
* `exclusive` covers every reachable prefix of a request. Neither proposed shared bank ever has two occupants.
* `conflict` gives a seven-step witness against assuming exclusive use of a bank combining the two simultaneous first returns.

[The audit](audit.mjs) builds the three physical layouts without stepping their solvers, projects their installed semantic components and checks the two poses give the same wiring. It probes each transparent component with B and C at every inlet. Lean follows the exported wires for all 15 named sources in each layout, checking both destination and bank identity. It also checks the sampled rocker and separator tables. The JavaScript extraction, reliable local behavior and eventual progress through tracks are assumptions. The proof supplies no mechanical clearance, torque or timing guarantee.

From the booklet directory, with Node 24 and Lean 4.24.0 on PATH, run

```sh
node joint-room/audit.mjs
node joint-room/test-contract.mjs
```

The second command prints six JSON lines. Each records Blind, Blind, Branch, Branch, Blind, Branch in one retained session. The test compares the original room, the regrouped room and its installed return components by marble identity. Each wire is cut separately from a reachable state. The first exit and rearming rounds are recorded separately.
