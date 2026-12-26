# UMC Reliability Lab

**Prove the rules. Try to break the implementation. Measure the machine.**

This directory is the reproducible benchmark companion to the FUN
universality proof. It does not introduce a second implementation of UMC.
The current campaign runs the direct primitive circuits from the canonical
student course through its pinned ideal and asynchronous VTech-Net engines.
These are logical devices, not stock-kit physical assemblies.

## Reproduce

From the repository root, with Node 20 or later:

```sh
node reliability/run.mjs 10000 6444582 /tmp/umc-reliability.json
cmp /tmp/umc-reliability.json reliability/evidence/net-10000-v2.json
```

The JSON records the Node version (use the same version for byte-exact
comparison), runner and source SHA-256 hashes, seed, stratum counts,
contacts, pending return contacts and every failed trial's input and
replay parameters. No dependencies or renderer are needed. The runner uses
the existing S/L graph and VTech-Net event rules, and checks their actual
observed crossings and full retained bit stores. Every observed native
contact must have a route in the existing conditional room topology.
This is not simulation of that route's geometry.

## Current campaign: conditional discrete events (v2)

| Circuit | Seeded trials passed | Deterministic corners |
|---|---:|---:|
| Shared switch (Branch and Blind, including bit flip) | 10,000/10,000 | 48 |
| Two-bit modulo-four loop | 10,000/10,000 | 24 |
| Two-bit INC | 10,000/10,000 | 24 |
| Two-bit DEC | 10,000/10,000 | 24 |
| Two-bit DECJZ | 10,000/10,000 | 24 |

One shared-switch trial performs twelve calls on one immutable closed
network, preserving both the bit and pending helper state throughout.
Four profiles alternate Branch/Blind (starting at either entrance) or
repeat just Branch or just Blind. Both the ideal and asynchronous engines
execute the same fixed wiring independently. This exercises repeated
entrances as well as alternating ones. The 48 deterministic corners
span two bits, four profiles, two fixed priorities and three idle
policies; the seeded campaign covers all 24 input/profile/idle strata.

Actual observed between-call return contacts in those 10,000 trials:

| Idle policy | Trials | Trials with idle activity | Idle contacts |
|---|---:|---:|---:|
| Hold | 3,324 | 0 | 0 |
| Drain | 3,346 | 2,439 | 13,983 |
| Random | 3,330 | 2,373 | 8,460 |

A separate fixed-priority control on the alternating network (seed 7,
initial bit 0) requires exactly 0, 10 and 8 idle contacts respectively.
Active plus idle plus pending contacts must equal the exact potential
(84 in this control). This is a regression for policy coverage, not a
physical time or reliability estimate.

One counter trial performs twelve complete laps without resets. Each
INC, DEC, DECJZ trial performs one transaction from a fresh declared
initial state. Their rows are byte-for-byte equal as JSON objects to
the v1 rows. No extra statistical sample is claimed from their rerun.

Systematic local exploration branches over both enabled-priority choices
from all 12 legal single-room entry states. It checks first exit, retained
bit, boundary stage, progress within 14 contacts and exact potential.
It visits 192 distinct (microstate, elapsed-contact) keys counted per
starting state, 324 priority edges and 30 terminal keys. This does not
enumerate the full multi-room schedule space, which is instead addressed
by the existing refinement theorems and the separate seeded network trials.

Three negative controls cut a carry, a borrow and a zero-repair wire.
Each must be detected by a crossing mismatch. Damaged configurations
are not part of the success denominator.

The current result is [net-10000-v2.json](evidence/net-10000-v2.json).
The original [v1 result](evidence/net-10000.json) and
[v1 runner](https://github.com/pauloabelha/umc/blob/0118b6d4786df49744bc777b77037e1601336c6b/reliability/run.mjs)
remain available. The v1 shared-switch pass count was genuine but its
nominal idle strata were not exercised: its direct room harness always
carried pending state without between-call idle contacts. Its 12 stated
corners represented four distinct conditions. V2 replaces that harness
with the actual network engine and verifies observed idle activity;
the evidence is not pooled with v1.
The formal direct and fixed universality arguments remain in
[the minimal audit](../research/shared-toggle/universality/MINIMAL-AUDIT.md)
and the independent [Mathlib bridge](../carneiro/README.md). This campaign
does not prove that all JavaScript implementations or all physical systems
satisfy Lean's model; it provides executable regression evidence.
The separate decrement circuit does not by itself provide shared INC and
DECJZ on one register; the shared-switch protocols and the full universal
compiler are distinct constructions.

## Qualification ledger

| Evidence tier | Current campaign | Claim boundary |
|---|---|---|
| L2 ideal graph | Exact finite input cross-check | Mathematical behavior of the model |
| L1 VTech-Net | Complete local exploration + 50,000 network trials | Conditional discrete-event semantics, not physical reliability |
| L0.5 mechanics | Separate exploratory component evidence | Not yet 10,000 qualified trials per circuit |
| L0 stock geometry/hardware | No qualified whole-circuit campaign in this lab | No stock reliability estimate |

The next experiments should cover the course's NOT, AND, OR, NAND, IF,
adder and JUMP through the actual adjacent-layer compiler chain; then
shared-memory INC/DECJZ, direct and fixed universal interpreters. Do not
substitute the specialized two-switch artifacts for general compiler results.

See [the experimental protocol](PROTOCOL.md) for the mechanics and hardware
qualification design. Never turn an incomplete or unsupported row green.
