# UMC-View · Tactile Logic (Marbly-8 prototype)
 
Launch `crystal.html` through the repository Vite build. The proof is
frozen at c751a9b; the simulator baseline is bd75b08. No Lean source or
32-bit implementation is changed.

| Layer | Evidence / qualification |
| --- | --- |
| L4 | Actual retained ROM, 16 opcodes; Fibonacci, 57 boundaries, B=89 |
| L3/L2 | Existing CPU constructor, 37,568 switches, exact 112,704-wire graph hash |
| L1 | Existing OneBarrelNet conditional scheduler, every crossing compared, full state at boundaries; independent replays use actual residual stages |
| L0 | **Open.** Integer logical projection only; no slopes, certified stock geometry, lift paths, or physical timing claimed |
| Observability | Every ideal cube ID maps bijectively to the actual switch; each native contact identifies a real model site; output ports are not additional components |

Both 3-D and unfolded 2-D use the actual switch IDs, state and events.
Manhattan connectors represent actual logical edges, not a route placement
certificate. Heat is a function of counted visits, never a fabricated
animation. The selected seven-site room lists the last recorded contacts;
clicking Next contact is inspection of the record, not a hidden change to
the executed machine. At transit, register values are provisional. At a
completed instruction boundary the complete retained vectors must agree.
Replay independently starts with exact retained bits, pending helpers and
debt and compares the entire endpoint under another schedule.
 
`node research/vtech/lab/test-crystal.mjs` tests graph SHA-256, injective
integer floorplan, all 57 checkpoints under 10 native schedules, exact cost,
and final register/memory values. This is a semantic prototype, not Gate 3
closure or a claim of 60 FPS on any device. No accelerated macro execution
is used. Slider rates are requested visits per second; actual rendering
throughput depends on the device.

## Static VTech parts lens

The optional VTech parts representation expands each ideal-switch glyph into
exactly seven native-site glyphs (262,976 unique indexed leaves). M-18
barrel and M-56 sorter silhouettes are manual/catalog-inspired static
miniatures, not measured CAD. The three lever silhouettes explicitly have
no qualified stock mapping. The three output ports are annotations, never
additional physical sites. The view uses static instanced shapes and a
cached unfolded atlas. Selection maps to native IDs `7 * switch + role`;
motion, helpers, and data come from the existing native boundary state.
Changing views, inspecting, or focusing does not step the simulator.
Run `node research/vtech/lab/test-crystal-parts.mjs` to reproduce the
ID and complete native-event audit.
