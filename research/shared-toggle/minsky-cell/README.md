# Seven-entry single Minsky cell, literal ideal routing

Minsky's 7-state/4-symbol interpreter now has one fully compiled local
cell at the level of deterministic ideal wires. The [pinned machine
table is Minsky (1967), §14.8.1, Table 14.8-1](https://cba.mit.edu/events/03.11.ASE/docs/Minsky.pdf#page=27).
This is **one tape cell**, not yet a connected finite tape or a
mechanical universal computer.

Store one two-bit symbol (0=00, y=01, 1=10, A=11). Use the prior
shared-bit bus, with seven distinct nondestructive high-bit inlets and
fourteen low-bit inlets. A high-bit result wires permanently to the
appropriate low-bit read entrance for that machine-control/high-bit
pair. The selected low-bit output routes through zero, one, or two
necessary flip lines, then the fixed neighbor connector or halt.
A flip arc can merge only if both remaining effect and exit agree.
Three high-blind and seven low-blind routes suffice here. Sharing is
across all seven controls; no full symbol memory per control.
The implementation physically replicates the two retained bits for
addressability, and counts every such copy in the actual graph.

At construction only, the pinned table determines wire destinations;
the execution engine knows neither machine control nor old symbol
as an external datum. It follows one primitive at a time. An independent
state-major fixture supplies the expected old-symbol cases at check
time (not used by the builder), and the audit verifies all physical
payload/auxiliary bit values, not just their decoded symbol.
All four initial symbols produce exactly identical wiring.

- 28 distinct table cases, including genuine q3-on-blank halt.
- 132 observed calls including mixed schedules, with no resets inside
  a word, terminating on halt rather than injecting another request.
- 7 inlet wire cuts independently cause a routing failure.
- 1,666 primitive sites; 4,998 fixed connections. Active cells require
  832–1,434 visits across these arcs; the halt case takes 916 visits.
  H costs 7×2×(6+14+3)=322 sites; L costs 14×2×(13+28+7)=1,344 sites.
  Administrative routing crossings, merge fixtures, return storage,
  accumulated losses and height are **not** counted.
- This is a strong practical negative for *this* compiler as a child
  assembly, not a lower bound or evidence against a more compact compiler.

Run python3 cell.py > rerun.json and compare with
gzip -dc receipts.json.gz. Summary includes every trial's exact step
count, both sizes, and SHA-256 of raw full receipts; compressed
receipts include initialized graph, every wire, and all individual
transits, observed twice byte-identically. Next build finite static
inter-cell transport and compare against the source interpreter, or
first replace expensive naive fanout with a smaller proved circuit.
Abstract compilation does not certify any coupling in the toy.
