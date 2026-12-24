# Workshop: source, traversal and physical realization

The owner requires an explicit chain from UI to MarbleC to Marbly to
recursive UMC Components to real VTech assembly. The UI must not implement
the game, reinterpret a state as a successful instruction prematurely,
or fabricate a physical circuit.

Three different mathematical structures must remain distinct:

- **Containment:** the finite recursive Component instance tree, with
  unique leaf ownership, local state, integer lattice cells and typed ports.
- **Wiring:** the fixed directed port graph, possibly cyclic. Flattening
  recursive instances preserves identity, not copies of shared state.
- **Execution:** an ordered sequence of local crossings. A completed
  traversal of a composite Component is the first exit from its boundary,
  with resulting retained state. It can revisit the same leaf many times.

The desired recursive trace-refinement theorem establishes that expanding
a composite traversal gives exactly the leaf events, exits and state updates
of the flattened graph, with the appropriate timing contract. A Marbly
instruction is a composite traversal; a high-level statement may compile into
several such traversals. The physical backend must refine those same events
by actual collision mechanics and port handoffs, not call a semantic
transition to steer the marble. At a pause the trace determines the active
boundary and local state, even if no source-level operation has completed.
This is the intended universal interface, **not** a claim that all stages
already use one concrete recursive IR or that this full theorem is proven.

## Implemented vertical slices

- The root workbench uses one horizontal ladder of native examples and the
  compiled game. Native Bit, Loop, Rails, One-bit loop, NOT, AND, OR, NAND,
  XOR, Half adder, Carry, INC and Counter call the existing semantic
  `createLesson` engine. Their top view is an orthographic projection of the
  very same box, compound, sphere and mesh bodies used by the 3D renderer;
  it does not invent rail positions. Current semantic checkpoints and
  reference cells are labeled as such. These are custom UMC models and
  preset routing gates, **not unmodified VTech**. Their source is native
  Component construction, not fictional MarbleC programs.
- Tic-tac-toe executes the original 128 Marbly ROM words on the fixed
  165,760-site S/L network. In the new side-by-side view, the conditional
  geometric route projection is separate from the retained switch raster.
  VTech 2D shows an explicit blocked state rather than synthetic geometry.
- Watch speed (0.25×–4×) affects compressed animation time only. Continuous
  watch advances another crossing only when the pending connection
  completes. Single-watch, slow/batch playback and manual stepping also
  remain. The game pauses when opening a native tab and resumes only on
  user action; no second interpreter runs.
- MarbleC compilation retains exact source statement spans on emitted IR
  nodes. Hash-consed nodes retain **all** source origins; the debugger
  lists possible spans rather than pretending to know a unique source
  location after merging. Unused or implicit halt origins are explicit.
  Last completed Marbly boundary data is decoded from real retained bits,
  while intermediate state is identified as incomplete. The raw switch
  raster and active site remain the authoritative in-flight state.
- DECJZ and Universal tabs explicitly disclose absent physical assembly.
  The stock physics lab remains an independent reconstructed-part view.

## Remaining gates

1. Unify the CPU's compact fixed-network lowering and native recursive
   Component storage (distinct representations today); prove trace
   refinement and source-to-target compiler correspondence in Lean.
2. Expose a full compositional traversal receipt with parent/child entry,
   first exit, local retained-state update and cell paths. Source maps
   alone do not prove correspondence; geometric projection is not proof.
3. Qualify actual stock parts and their shared-switch, merger, lift and
   port-adapter contracts; generate a concrete part/pose/port/cell manifest.
   Reject missing mappings; only this manifest can generate the actual
   VTech 2D and 3D views. The conditional plan is not that manifest.
4. Independently test physical and semantic traces on the same fitted
   assembly, including cuts, repeated visits, asynchronous transitions,
   reset and pause. Stock game fit remains open.

## Verification

`test-component-workshop.mjs`: side-by-side geometry, view gate,
speed control, pause during continuous watch, source spans and unchanged
ROM hash, native lesson output and geometry identity, blocked lesson,
return to frozen game and full opening crossing count. In addition
`test-marblec.mjs` covers 816 cases, `test-game-rom-contract.mjs`
covers 81,360 full boundary words and five primitive samples,
`test-semantic-ladder.mjs` covers 52 native cases, existing game and
exact connection-watch browser tests remain unchanged.
