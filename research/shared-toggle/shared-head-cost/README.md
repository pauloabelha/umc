# Shared-head return cost probe, not a full centralized interpreter

The prior mechanically coupled challenger projects 31 active stations
per tape cell (21 selectors + 10 blind actuators), plus transport.
An alternative makes the per-cell storage mostly passive and pays
instruction decoding once in a separate core. But a marble returning
from a field of shared memory must not lose either its caller/control
context or its address. A common return is not an addressed jump.

## Two-address literal model

The smallest boundary witness here demonstrates one reusable
access/execute/return operation. Two separate primitive sites are
the memory bits. A physically different explicit head bit is encoded
by an eight-site nondestructive-read/two-blind-line bus. Both address
values use one shared external entry. The head's read selects a
fixed outbound wire to memory 0 or 1, preserving the address. The
selected memory's one primitive flips it and branches on the **old**
data bit. Same-data return outputs from the two address locations
merge into one shared core channel, while the two data cases remain
on distinct return tracks. Each of these tracks enters its own
blind-flip line on the same retained head. The next address is
its complement, and the terminal wire still identifies the old
data. No caller or address lookup is performed by the runtime.

| Measured ideal count | Value |
|---|---:|
| Explicit primitive sites (8 head/core + 2 memory) | 10 |
| Fixed wires incl. unused blind outputs | 30 |
| Persistent calls | 32/32 |
| Terminal transits each | 23 |
| Cut return wires causing stop | 4/4 |

Tests run all eight coherent initial states and four consecutive calls
each without resetting. For every case exactly the selected memory
site is touched once and the remaining nine primitive bits satisfy
the expected physical-state contract. Cuts can strand the operation
after its data changed; this is not transactional rollback.

This witness has **one fixed command and two addresses**. It cannot
stand in for a seven-state machine: no machine-control return,
same-address write-back request, arbitrary head move, memory-bank
crossing or recirculation has been demonstrated. An N-cell universal
version needs (a) a finite, visible head/address encoding accessed
through distinguishable tracks, (b) preservation of machine state
while payload moves through shared read routes, (c) data-specific,
perhaps merged return preserving that state and address until write
completion, and (d) an explicit re-dispatch and direction update.
A return that merges all four symbols or releases address too soon
does not meet those obligations. Main traffic revisits the core at
least once per read and again when a write requires second traversal.

## Crossover model

Use counts in one consistent equivalent physical-station unit. A local
compiled solution is roughly 31 N *active stations* before adding its
transport; centralized is C + A0 + N(m+a). C is one instruction core,
A0 one fixed head/address controller, m the per-address data/read/write
mechanism, and a the incremental addressed outbound/return/merge
overhead per address. Centralization breaks even only if m+a<31 and
N>(C+A0)/(31-m-a). This formula assumes linear incremental address
routing; if it grows superlinearly, substitute its actual T(N).
Our ten-site witness does not estimate these constants for Minsky.

Only as a sensitivity example, assuming equivalent units and C+A0=100,
m+a=15 gives first strict win at 7 cells; m+a=25 moves it to 17;
m+a>=31 never wins under this simple model. Length, simultaneous
caller separation, supports, motor lifts, transit latency and energy
could reverse a station-count win. A useful physical next step is a
same-address *read → common core → write-back* bench, with address
held explicitly while returning an old data bit; then merge failure
and branch inversion can be tested before another universal layout.

Run python3 head.py > rerun.json; compare to receipts.json.
The existing kernel and shared-bus implementations are vendored.
The results are ideal routing only, not kit, gate or universality proof.
