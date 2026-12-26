# UMC Reliability Lab

**Prove the rules. Try to break the implementation. Measure the machine.**

This directory is the reproducible benchmark companion to the FUN
universality proof. It does not introduce a second implementation of UMC.
The first campaign runs the direct primitive circuits from the canonical
student course through its pinned ideal and asynchronous VTech-Net engines.
These are logical devices, not stock-kit physical assemblies.

## Reproduce

From the repository root, with Node 20 or later:

```sh
node reliability/run.mjs 10000 6444582 /tmp/umc-reliability.json
cmp /tmp/umc-reliability.json reliability/evidence/net-10000.json
```

The JSON records the Node version (use the same version for byte-exact
comparison), runner and source SHA-256 hashes, seed, stratum counts,
contacts, pending return contacts and every failed trial's input and
replay parameters. No dependencies or renderer are needed. The runner uses
the existing S/L graph and VTech-Net event rules, and checks their actual
observed crossings and full retained bit stores. Every observed native
contact must have a route in the existing conditional room topology.
This is not simulation of that route's geometry.

## First campaign: conditional discrete events

| Circuit | Seeded trials passed | Deterministic corners |
|---|---:|---:|
| Shared switch (Branch and Blind, including bit flip) | 10,000/10,000 | 12 |
| Two-bit modulo-four loop | 10,000/10,000 | 24 |
| Two-bit INC | 10,000/10,000 | 24 |
| Two-bit DEC | 10,000/10,000 | 24 |
| Two-bit DECJZ | 10,000/10,000 | 24 |

One trial of the shared switch performs twelve alternating branch/blind
calls using the retained bit *and* helper stage. One counter trial performs
twelve complete laps without resets. Each INC, DEC, DECJZ trial performs
one transaction from a fresh declared initial state. The seeded campaign
samples all input states and inter-call helper policies; the coverage
counts are in the receipt. Deliberately fixed control-first and helper-first
schedules are tested separately.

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

The committed result is [net-10000.json](evidence/net-10000.json).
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
