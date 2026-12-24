# Bounded TreeRAM(1,2) and cut/transport limits

## Literal implementation

The 54-site design has nine 6-site S/L readers. There are three replicated
physical address pairs (one for READ, XOR-low, XOR-high), one low-bit
reader and two synchronized high-bit readers per word. Each reader has
two paired data switches and four ready-bank selectors (initialized 1).
These selectors implement entry duplication exactly as
research/vtech/lab/sl-network.mjs's existing Builder.reader with one
write entrance. Both high-bit replicas are updated by a single physical
write traversal, and address toggling visits all three address copies.

A single control token enters one of four named operation inlets:
readEntry, toggleLowEntry, toggleHighEntry, toggleAddressEntry.
The first three operations use the retained address; the last changes it.
READ uses four distinguishable exterior exits (the actual word values),
not hidden native access to storage. All writes/toggle-address exit 4.
Every caller starts at the same entry for the same operation; all ready
flags have the same value independent of the stored words. The address
and both words are explicit retained-state encoding. No output is
decoded by inspecting a local bit under the cut.

TreeRAM12.lean includes the complete literal fixed wire table and tests
all 32 (address,word0,word1) initializations for EACH operation, 128
states/operations in all. Words are 0..3. Exact first-exit receipts are
generated from actual leaf execution and independently checked against
the expected state including all 54 retained bits. A read restores
everything; XOR-low/high writes update only the selected word's relevant
replicas and restore every flag; toggle address updates all address
copies and leaves both words alone. Full-word STORE is not implemented:
XOR writes are actual bounded operations, not a general RAM interface.

## Exact discrete resources

TreeRAM12Costs.lean checks every same input for exact switch-call counts:
READ 24 + 4*(address + popcount(selected word)), range 24..36;
XOR-low 18 + 4*address; XOR-high 28 + 4*address; toggle address 30.
The summed conditional room contact budget is 7 times the call count
(the actual sequence uses equal numbers of S and L). This is the exact
native contact budget including eventual residual helper returns.
For READ, read_native proves native execution from ANY matched boundary
state for EVERY allowed schedule, with exact contact potential
executed contacts + end debt = 7*switchCalls + start debt. This is not
a count of physical transport, elapsed time, or mechanically qualified
lift cycles. All other accepted leaf receipts can use the same generic
native metered theorem.

The mergedCut negative control rewires all read outputs to exit 0
without changing any internal component. Two distinct words then have
the same genuine observed cut [0], and the original read certificate
fails. Deleting the distinguishing last event also fails. 
TreeRAM12Interfaces formalizes pairwise-distinct actual transcripts
for the four words at either fixed address, independently of the other
word and with fixed caller/ready state. The typed hierarchy is constructed
from the fixed graph with exact flatten equality (blueprint_exact).

## What the asymptotic question means

TreeRAMCapacity formalizes finite transcript counting, impossibility
of encoding arbitrary 2-bit words in 3 single-departure outlets, and
the 4 MiB lower bound of 33,554,432 physical retained bits if binary
storage is the only carrier. Any extra retained carrier must count.
TreeRAMTransport formalizes a single-departure width bound 2^w <= outputs;
serial binary transcripts need >=w binary observations if fixed length.
This specimen is the *wide* four-exit architecture. Extending such a
single-departure word-return cut to width w requires exponentially many
distinct exits; the replicated branch readers used here are not a
linear-size general proof. A serial protocol and non-replicated caller
return must instead be designed and proved. The cut lower bound does
not refute O(k+w) local switch visits in another architecture.

The separate transport_cube_bound proves 2^k <= (2D+1)^3 if distinct
addressed words have distinct designated cells all within D unit
neighbor hops from a single root: the cube is explicitly enumerated.
It is conditioned on one representative cell per word, root and
unit-neighbor movement; it does not apply to unmodeled co-location or
arbitrary nonlocal motion. Consequently logarithmic *switch visits*
cannot by itself imply logarithmic rail distance. For k=20, the smallest
cube radius satisfying this necessary condition is 51 lattice cells
(101^3=1,030,301 < 1,048,576; 103^3=1,092,727). This is a weak packing
lower bound, not a computed VTech layout or a transport implementation.

## Reproduction

Lean 4.24.0, warningAsError, exact Gate 0 integrated source build.
Compile TreeRAM12, TreeRAM12Costs, TreeRAMCapacity,
TreeRAM12Interfaces, TreeRAMTransport in dependency order. All report
only propext, Quot.sound, Classical.choice as applicable; no sorry or
custom axioms. Independent JS replay (node tree-ram12-replay.mjs /path/to/research/vtech/lab/sl-network.mjs) checks all 162 wires against the existing Builder.reader, and verified all 128
operation/state cases and exact resource ranges. This bounded specimen
does not close Gate 1, does not claim optimal site count, and does not
establish real stock feasibility.
