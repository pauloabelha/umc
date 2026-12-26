# Marbly8 CPU RAM region binding

The actual CPU wire artifact includes the 488 RegisterCells of the
proven serial 16×8 RAM generator and no copied exterior B data cells.
The emitted ram-projection.json records resolved shared register caller
entries (per bit: R,W0,W1), ten resolved completion rails and ten raw
RAM entries. Marbly8RAMProjection.lean checks the format, then the
entire 23,424 wire region versus the original Lean generator after
explicit static relocation/substitution. It also checks that all ten
raw operation entries agree with the exact original projection.

The kernel-checked lemma checked_ram_region obtains exact region and
entry equality and accepted CPU instruction status from accepted
combined checker data. Existing instruction_honesty and instruction_native
then give actual first-exit/ISA/native refinement for that receipt.
No new claim of universal existence for all inputs or physical geometry.
Concrete accepted receipt status is executable Lean validation, not
kernel reduction of huge input arrays. Standard axioms, zero sorry.

With pinned Lean 4.24 and existing module path:

    lean -DwarningAsError=true -o Marbly8RAMProjection.olean Marbly8RAMProjection.lean
    lean -DwarningAsError=true --run CheckMarbly8RAMProjection.lean certificates/circuit.json certificates/layout.json certificates/ram-projection.json certificates/receipt53.json
    lean -DwarningAsError=true --run CheckMarbly8RAMProjection.lean certificates/circuit.json certificates/layout.json certificates/ram-projection.json certificates/receipt55.json

Accepted actual STORE receipt53 10,168 events and LOAD receipt55
6,136 events. Regenerate files from CPU test script. Negative controls:
(1) graph.wire[3*layout.ramBase] := -3;
(2) projection.ramPortProjection[2][1] := projection.ramPortProjection[2][2].
Both rejected by structural region/entry checker before receipt replay.

Final replay compiled against the frozen CPU source SHA256
39bda6d3b6d40de7fb098c706453b40b19a8f7badf50b3fca64cf2d33a160d7d
with its stronger exactTemplate/caller-marker and capacity checks.
checked_ram_native directly combines exact region equality and
modeled NativeStep for every admitted Schedule from matching state.
Both positive receipts accepted and both negatives rejected on final snapshot.
