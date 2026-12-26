# Parameterized static shared caller-return (single-output write)

A literal four-leaf marker per caller, both retained marker copies zero
and two auxiliary copies one at ready boundary. Arming flips just its
retained pair in 6 visits (3 S/L each). Scanning unmarked marker restores
it in 8 visits (4 S/L each); scanning marked marker clears it in 2 visits
(1 S/L each). Fixed descending scan; caller index i of n visits n-1-i
skipped markers. No caller identity travels through the merged wire.

CallMux attaches one actual 16-site RegisterCell, one fixed write
operation (W0 or W1) per generated graph. No register duplication.
All marker request outlets wire to the same writer, its completion
wires to scan, and selected caller exit is i+2. Total 4n+16 sites.
Exact count 6+writeVisits(old,target)+8(n-1-i)+2. Exact S=L=count/2.
All markers and auxiliary sites restored. Charged native contacts
7*count, actual raw contacts differ by helper return debt.

Formal files: CallMarker, CallMux, CallMuxTyped. All axioms audits
standard [propext, Classical.choice, Quot.sound], no sorry.
CallMuxTyped gives validSL, exact typed blueprint flatten and public
entry identity, receipt and native all schedule contract. Proof on
conditional one-barrel model, not stock physical geometry. Read and
simultaneous independently selectable W0/W1 are not yet covered in this
single-target graph.

Reproduce from prior-art checkout containing RegisterALUWordNative
and SerialRAMRouting: add the three files to Lean library roots or run
lean -o CallMarker.olean CallMarker.lean, lean -o CallMux.olean CallMux.lean,
lean -o CallMuxTyped.olean CallMuxTyped.lean with LEAN_PATH containing
the dependency oleans and this directory. Then:
    lean --run ExportCallMux.lean > mux.json
    node test-mux.mjs /path/to/research/vtech/lab mux.json

Native tests independently rebuild every wire via Builder, all n in
1,2,4,8,32; fixed targets 0/1, both initial bits, every caller,
10 distinct schedules and consecutive repeated calls retaining helper
stages. 3760 calls, 409400 visits. Every severed entry rejected.
2995444+164977=2865800+294621 contacts/debt aggregate.
