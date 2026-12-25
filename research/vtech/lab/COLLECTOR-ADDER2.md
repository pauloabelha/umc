# Two-bit connected adder (model)

Inputs A,B in 0..3; result in 0..6. Five data toggles (B0,B1 and S0,S1,S2).
One marble decrements B; when it succeeds it increments S and returns to B0.
The final decrement underflow stops, leaving B=11 and S=A+B. The overflow exit is distinct and not reached with legal inputs.

The two-bit plan is built by `derive-collector-adder2.mjs`: restrict the functional graph by removing B2/S3 and all their incident transport chains, preserving all other exact parent placements and port mates. The two now-unary M03/T10 collector pairs remain in the routing; their unused inlets are declared unserved boundary inputs. No claim of minimized routing. 208 model leaves, 211 mates, 34 modeled wheels; 42 fewer leaves than the three-bit layout. Both visual modes use the same BoundAssembly; no host-language addition computes the displayed answer.

Plan SHA256 f038f4fda48eba7e43f595ba9295568ee3cfa22f2a901b5cc75bc61291b469bb. Run:
```sh
node research/vtech/lab/derive-collector-adder2.mjs
node research/vtech/lab/test-collector-adder2.mjs
node research/vtech/lab/test-collector-trace.mjs
```
All 16 pairs ×10 repeated deterministic executions passed; 32,400 actual semantic leaf visits, 5,580 lift visits, 640 observed instruction boundaries, all 208 leaves reached, longest run 407 visits. Every 211 single-wire cut and 208 single-part vertical displacements rejected. Three sampled state assignments cover both poses of every toggle; 12,565 occupied coarse cells, 1,387 nearby mating seam pairs, no nonmate or distant overlap in coarse screen. This is not continuous swept-clearance or support qualification. 21 connection families/edges remain open (8 collector approaches, 13 unidentified toggle connections). Stock identity, measured dimensions, supports, reliable capture, input cradle and catcher and physical tests remain open. No physical trials or new Lean theorem claimed.

Mobile tests: actual same cursor across both render modes, one-leaf step and pause, camera follow, 3+3=6 and 2+2=4, exact log/export, 390px viewport. Existing 3-bit test also passes. Build via root Vite config; `ADDER_WIDTH=2` runs the two-bit UI test.

## L0 qualification follow-up

[Stock qualification dossier](evidence/adder2-stock-qualification-2026-12-25/README.md):
the exact placed circuit's minimum integrated coverage suite, all 21
unqualified edge witnesses, local rule fault tests, source-backed candidate
identification and ordered physical acceptance protocol. A single 3+3
run covers every connected edge and nine reachable local rules; this is
not a substitute for all-input correctness or testing the inaccessible
overflow rule separately. The stock and hardware verdicts remain open.
