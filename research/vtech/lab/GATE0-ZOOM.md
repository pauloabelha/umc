# Gate 0.3: UMC-Zoom, conditional VTech-Net microscope

The live Tic-tac-toe workbench now executes a second, independent state
machine underneath each actual S/L crossing. A pause allows an instruction
to be replayed from its **recorded real instruction-entry state**, not
from a partial intermediate state or an ISA interpreter's prediction.

## Representation and correspondence

| Layer | State and transition |
|---|---|
| UMC-IR executable | Fixed `wire[3*site+exit]`, actual stored bit array, encoded entrance `2*site+line`. `BitCPU.step` is unchanged. |
| Conditional VTech-Net | Same fixed destinations, one resident helper, one tipping barrel B, one material sorter X, data lever D, control phase lever C, helper phase lever H, and two arm sorters S₀/S₁ at each ideal site. |
| Boundary storage | A site's next-arm bit and **actual** return stage (waiting, sorting, resetting). These determine both the helper position and H orientation and require C's ready orientation. The physical last-arm tilt is the complement of the model bit. |
| Microstate | Both marble positions, data next-arm bit and both phase next-arm bits. Each event is one barrel release, sorter, or lever contact. |

`one-barrel-net.mjs` is a direct executable transcription of
`MarbleRelay.OneBarrel.start`, `moveC`, `moveH`, `tick`, `collect`
and `OneBarrelNetwork.idle_step`. The control leaves a room only at its
actual first exit, and that observed channel selects the next fixed wire.
An S call contacts D and an arm sorter; an L/T call releases at B twice and
its helper contacts D. An inactive helper can advance along its unfinished
return path by at most two actual contacts. The network schedules these
independent returns before the next room entry, a concrete instance of
the native Lean `Delay.elapsed` and `Delay.localOrder` model. No physical
timing, unrestricted collision model, fairness beyond enabled-order
local progress, fitted transport or stock-part validation is implied.

At a first exit, no helper is silently returned to B. The actual residual
stage and its debt (0, 2, 1 respectively) remain in the network's own
state. The exact count invariant is

    executed_contacts + current_debt = required_contact_cost

where required_contact_cost accumulates 2 per S and 12 per L call from
initial rest, including unfinished end-of-trace returns. Over a replay
interval the same identity adds the initial debt to its right-hand side.
This counts modeled **room contacts**, not wire transport, lift cycles,
or mechanical elapsed time. Different admissible orders can yield different
residual stages, so only the projection is required to match bit-for-bit.

The two executions share only the immutable graph and externally supplied
initial/loading/input data. The lower runner never receives the ideal
crossing or a predicted bit. A post-event monitor compares site, entrance,
old bit, observed outlet, written bit and next wire; every actual ISA
boundary also compares the complete retained bit array and token location.
The observer does not edit either machine. At a user reset, a new explicitly
initialized game begins. The existing external four-latch input and
HALT-to-entry launch are common inputs; their stock mechanical realizability
remains open.

## Replay and UI

`captureCheckpoint` records the full ideal and lower boundary arrays,
pending-helper index and accounting counters. It rejects a disagreement.
`zoomInstruction` restores copies of that recorded boundary and executes the
actual next instruction, using the same encoded ROM switches, across five
admissible policies: control priority/hold, helper priority/drain, and three
seeded randomized variants. It checks every primitive crossing and all
165,760 endpoint retained bits and the actual next entry/HALT. No native game
evaluation drives the simulation. The debugger leaves the live ideal and
lower arrays, both cursor states and the paused route animation unchanged.
It can also replay the last instruction after HALT. The main workbench
shows measured contact/debt counts and actual contacted room parts rather
than fabricated physical traces. Stock VTech remains explicitly blocked.

This is executable correspondence evidence. The native Lean local law
`meetings` (`OneBarrel.lean`) and network projection
`project` (`OneBarrelNetwork.lean`) establish the abstract all-order
properties for their respective models. The browser's JS checks are
not themselves kernel proofs or a proof that any unmodified stock toy
implements these hypotheses. This track does not close Gate 0.1 or 0.2.

## Reproduction

Exact app base: `65475cf500e14c57034f4ea200ef85757c41625a`; exact Lean
base: `09cc4a565ad731d279decc8c616d5a2fb7b239a2`. Lean source hashes
checked against both pinned repository blobs:

* `Relay.lean`: git blob `39427001be4024a4c0c79bb61eb679e2306fa719`
* `OneBarrel.lean`: git blob `d077764b28f397dae573e7971a5841c7aea6921c`
* `OneBarrelNetwork.lean`: git blob `def85e9e0bbc8bf758703150408ce38e59eae913`

With Lean 4.24.0 and Node 20+ from repository root:

```sh
# From the repository's existing universality Lake project:
cd research/shared-toggle/universality
lake build
lake env lean ../../vtech/lab/OneBarrelZoomExport.lean > /tmp/native.tsv
cd ../../..
node research/vtech/lab/test-one-barrel-zoom.mjs /tmp/native.tsv
npm run build
python -m http.server 4298 --directory dist
# In another terminal, optionally set CHROMIUM_EXECUTABLE to installed Chromium:
node research/vtech/lab/test-zoom-ui.mjs
```

The local run freshly compiled the exact Relay and OneBarrel sources with
Lean 4.24.0 directly into an isolated build directory, then ran the exporter.
It did not rebuild the entire Lean library (that is a separate Gate 0
integration obligation). `npm run build` passed; standalone test copy does not
include the root `tests/` directory, so `npm test` was not run here.
All 1,956 exported rows (648 full state tuples × collect and both tick
orders, plus 12 starts) agreed exactly with JS. All 196,608 local priority
words (12 legal starts × 2^14 possible prefixes) reached the expected first
exit with exact potential accounting. Corrupted wiring and residual
checkpoint were rejected; a pending helper survives repeated calls;
mutating a contact observation cannot change live room dynamics.
24 game moves exercised 387,408 actual primitive crossings, 630 full-array
instruction boundaries, and 38 checkpoint replays across five distinct
policies each. Browser passes at widths 320, 390, 1440 covered a paused
mid-route first instruction replay across five policies (168 calls), full
first X move (12,988 calls; 90,916 contacts), subsequent O move (cumulative
28,364 calls; 198,546 contacts + 2 owed), pause-preservation, and explicit
reset. No stock-part, layout-fit or physical-energy claim.

For visibility, the UI reports mode-specific contacts and the first room's
actual event history. This is Gate 0.3 runtime/observer evidence; the final
gate still requires the integrated formal adapter, typed hierarchical
elaboration and full proof-library build. The game frontend remains the
existing tested bounded MarbleC DSL; VTech stock geometry is still absent.
