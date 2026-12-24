# Shared RegALU + serial RAM bus, bounded 2-bit integration

This circuit integrates the same physical A/B register bits used by
the 108-leaf RegALU digit, not a host-level transfer between two
different machines. It preserves the actual 216-site RegALU word
and the first ten 16-site cells of SerialRAM12 (six retained address
replicas, two 2-bit words). It does not allocate the original
serial RAM exterior data register cells. B0/B1 are the destination:

- LOAD: real address reader → selected RAM read → observed R0/R1
  selects actual shared B bit W0/W1 → next digit.
- STORE: actual shared B bit read → observed R0/R1 selects address
  reader → selected RAM W0/W1 → next digit.
- ADD: the exact RegALU word, same B bits, arithmetic without copying.
- READback: a second actual LOAD visits both selected RAM cells and
  writes their actual observed bits to B again.

The shared B external register operation exits are intercepted by
80 extra marker leaves, with physically retained one-hot caller
identity (external operation vs RAM transfer). The complete graph
also includes 56 command-level marker leaves for LOAD, ADD carry
return and STORE. There are 512 ideal S/L sites: 216 ALU,
160 original serial RAM, 80 bit caller markers and 56 command markers.

All actual internal ALU and RAM component wires are preserved modulo
the static placement; only original public operation exits or original
D-register references are redirected. Kernel-checked Bus.alu_embeds
and Bus.ram_embeds compare every original wire, not just a result.
The independent JS builder also checks both exact projections
against the prior Lean exports.

## Public interfaces

19 public entrances: LOAD, STORE, SETADDR0, SETADDR1, ADD0, ADD1,
PROGRAM, then six A/B R/W operations per physical digit (high
then low). BusData.entries contains literal primitive inlet addresses.
24 exits: LOAD0, STORE1, SETADDR2/3, ADD carry4/5,
per-digit external result ports6–21, fault22, program completion23.
Other continuation rails remain inside the composed graph.

PROGRAM is a single traversal with four actual stages
LOAD→ADD0→STORE→READback at the retained address. Command-level
caller markers distinguish PROGRAM from external LOAD/ADD/STORE
and distinguish the first LOAD return from the actual final readback.
Both arithmetic carry outcomes are real physical routes: ordinary
ADD reports distinct carry exits; PROGRAM explicitly discards
overflow after its caller-specific return (two-bit modulo computation).
No host relaunch, copy, lookup, or reset within PROGRAM.

Concrete witness starts address1, M0=1,M1=2,A=3,B=0:
- Actual step 138: after LOAD, B=2; next cursor=965.
- Actual step 446: after ADD0, B=1, observed carry1 (event 409,
  zero-based); next cursor=1017.
- Actual step 666: after STORE, M1=1; next cursor=929.
- Actual step 802: after READback of both selected RAM bits, B=1,M1=1;
  actual program exit23. Unselected M0=1, address and A are unchanged.
  All 512 retained bits and marker auxiliaries checked.

401 S and 401 L visits, exact charge 5614 modeled room contacts.
Helper stages may retain outstanding debt; contacts+endDebt =
charge+startDebt. No physical millimeter geometry or stock appearance
is inferred.

## Verification and scope

BusData.lean: generated static table, full initial marker template
and exact routing projections. Bus.lean: typed 19-in/24-out blueprint,
fixed 512 sites, per-port exact flatten and actual entry; exact
original-wire embedding; independent specification for all 19 public
operations. accepted_sound and accepted_native prove any accepted
literal receipt has the exact first exit, hierarchy replay, and every
admissible native schedule reaches matching complete retained state
with exact aggregate contact-debt conservation. literal_native
provides the same guarantee for a proved literal replay directly.

BusCheck.lean: the imported witness check validates initial/final arrays
against the independent specification and uses actual nextBoundaryReplay
to check all 802 events and exact charge. Theorems witnessCheck_sound
and witness_native derive first-exit and arbitrary-admissible-native-
schedule correctness from an accepted witness. checkedCase_sound
ties the successful executable case check to an accepted actual receipt
and exact charged cost. The full witness is executable Lean validation,
not a specialized kernel by-decide proof. The implications and original
wire embedding are kernel checked. Direct kernel reduction of chunks
of the giant concrete input was memory-killed; preserved failure log
and generator do not enter any accepted proof.

Ideal JS and executable Lean independently checked all 9,728 logical
starts/commands (512×19), 1,024,512 literal leaf visits; PROGRAM range
608–824. Lean full replay took 22.4s. External 802-event witness accepted
in 1.2s. Native room replay repeated all 512 PROGRAM starts under ten
scheduling variations and all 9,728 starts/commands under one
schedule, plus persistent mixed-operation sequences without resets:
15,488 accepted operations including 5,668 complete PROGRAMs,
4,744,542 actual S/L visits. Compared every event with ideal crossing,
all retained bits at each program boundary, actual carry, and both
actual selected memory cell reads during the final readback.
33,938,407 modeled contacts +681,625 final per-call debt =
33,211,794 charge +1,408,238 initial per-call debt =34,620,032.
Deliberately broken PROGRAM entry rail rejected.
Corrupted witness old bit, final bit and missing event all rejected by
executable Lean.

No full CPU/ISA, general-width shared bus or physical stock-kit
qualification is claimed. Exact program witness and bounded full-state
validation do not amount to a uniform parametric theorem for the bus.
Generic accepted-receipt soundness does not assert that every bounded
case passes; this is independently checked above.

## Reproduction

All paths below relative to prior-art. Generate actual prior exports
from the exact RegCell, RegALU word and SerialRAM12 Lean modules:
    lake env lean --run ExportRegister.lean > /tmp/register-cell.json
    lake env lean --run ExportRegisterALUWord.lean > /tmp/word-lean.json
    lake env lean --run ExportSerialRAM12.lean > /tmp/serial-ram12-export.json
    node build-bus.mjs ../research/vtech/lab /tmp/register-cell.json regalu.json /tmp/word-lean.json /tmp/serial-ram12-export.json /tmp/bus.json
    node emit-bus-lean.mjs /tmp/bus.json /tmp/BusData.lean
    cmp /tmp/BusData.lean BusData.lean
    lake env lean -DwarningAsError=true --run ExportBus.lean > /tmp/lean-bus.json
    lake env lean -DwarningAsError=true --run CheckBus.lean /tmp/bus-witness.json
    lake env lean -DwarningAsError=true --run CheckBus.lean --all
    node test-bus-native.mjs ../research/vtech/lab /tmp/register-cell.json /tmp/bus.json
    lake build

All three Bus theorem modules compile warningAsError, no sorry and
standard Lean axioms only. CLI exporters are not imported as library
roots. The failed direct witness reducer is not a build root.

Generated exact artifact sizes (bytes): bus.json 28,386;
bus-witness.json 50,737; lean-bus.json 8,438; BusData.lean 8,674.
Source artifact SHA256s: bus.json a7454b2339ea570ef6e963e23523c0bc338eb5b88a0ca8e427107c163cf61d6d,
bus-witness.json 68a125dbe8068da0e494289b1891a769bd2d043dd5ce0161ec906100197555d4,
lean-bus.json ca86f0bce6f8c597f4f6acd2ab43862b4ba86d48a4594c1e348e9ac3b6af9b78.
