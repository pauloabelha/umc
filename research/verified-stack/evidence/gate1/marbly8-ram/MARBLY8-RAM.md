# Gate1A Marbly-8 serial RAM interface

This is the proven serial baseline specialized to k=4,w=8, followed
by an actual shared-register substitution. The baseline generic theorem
is closed; the actual shared-register graph has representative accepted
certificates and native schedule tests, not yet a universal all-state
shared-caller refinement theorem.

## Standalone original graph

16 addressable 8-bit words. 496 RegisterCells (360 address replicas,
128 actual memory bits, 8 exterior bits), 7,936 S/L sites, 23,808 wires.
LOAD/STORE exact cost 544+10Hamming(source,destination).
Digit setter d=0..3 updates 24·2^d actual replicas, costs 192·2^d or
432·2^d; complete address transaction 2,880–6,480 visits.
ExportMarbly8RAM.lean exports the actual proved layout; original exact
typed flatten theorem applies to shape 4,8. Independent replay compares
every wire, entry and initialized retained cell, 2,816 operations.

## Shared B interface

appendMarbly8RAM(g,reg,hooks,{address,memory}) appends only the 488 RAM
cells (7,808 sites), no exterior registers at all. reg is the exported
actual RegisterCell routes, entries and ready states. Hooks:
* read(i,on0,on1) returns a physical caller entrance to actual B_i READ.
  The observed R0/R1 outputs must go to those actual decoder entries.
* write(i,v,onDone) returns physical caller entrance to actual B_i W_v.
  The completed writer's marble follows onDone.
* loadDone,storeDone, setDone(d,v) are physical completion destinations
  (or reserved compile-time placeholders resolved before simulation).
* returned setEntries[d][v], d=0 MSB, i=0 low bit; loadEntry,storeEntry
  and actual physical memoryBitSites[address][i], addressBitSites.
No host register reads or writes take place at runtime; hooks execute
only during untrusted static graph assembly.

The standalone shared fixture has exactly 8 B RegisterCells (128 sites)
and 320 actual caller-marker sites. CPU and RAM use the very same B
cells through separate caller ports. Total 8,256 S/L sites. Compared
all 23,424 relocated actual RAM wire destinations and ten operation
entries against the original Lean export. All state arrays initially
match. All 7,680 sequential CPU writes, address setters, STORE, LOAD
and CPU reads pass (256 cycles, no resets). Logical memory, actual B,
address replicas, all ready-cell flags and caller marker frame checked.
Two-caller fixture cost (not future CPU bigger banks):
LOAD=672+10Hamming, STORE=832+10Hamming. The overhead is 16 visits for
each RAM CALL B write and 36 visits for each RAM CALL B read (caller1).
The LOAD tests deliberately change all 8 bits, cost 752; STORE observed
852–892. Ten independent conditional native one-barrel schedule runs,
300 actual operations, 70,210 visits, 493,292 modeled contacts, with
pending return debt exactly accounted including nonzero initial stages.
No stock geometry or physical collision claim.

## Kernel checked imported witness soundness

SharedRAM8Check.lean: exact region embedding into original generator;
valid circuit, physical B sites/unchanged internal RegisterCell wires,
declared entry projection; canonical initial spec (addr=15, words 1..16,
B=0, actual RAM and B arrays); final expected state obtained by independent
full-frame replacement (LOAD B=16, STORE selected memory=0). Literal
positive first-exit receipt checker validates whole trace and actual
full final retained state. accepted_sound gives exact RAM embedding,
spec frame, typed blueprint and actual first exit. accepted_native
gives same traversal under every admitted modeled Schedule with any
FullMatches native state; accepted_from_rest establishes matching
initial rest and exact modeled contact potential.

CheckSharedRAM8.lean executes check on supplied JSON. Accepted 682-event
LOAD, 842-event STORE; skipped-first-event mutations rejected. The
concrete acceptance is executable, NOT kernel reduction of huge
data constants; the implication from accepted data to trace/native
theorems is kernel checked. Zero sorry, standard axioms only.
Do not generalize this conjunction to all inputs or actual CPU caller
mux until compositional dynamic refinement is finished.

Run with existing pinned Lean 4.24 project search path:

    lean -DwarningAsError=true --run ExportMarbly8RAM.lean > marbly8-ram.json
    node test-shared-ram.mjs /path/sl-network.mjs /path/register-cell.json marbly8-ram.json .
    lean -DwarningAsError=true -o SharedRAM8Check.olean SharedRAM8Check.lean
    lean -DwarningAsError=true --run CheckSharedRAM8.lean shared-ram8.json load-receipt.json
    lean -DwarningAsError=true --run CheckSharedRAM8.lean shared-ram8.json store-receipt.json

Rejected receipts must exit nonzero. Graph/witness JSON regenerates from script.
