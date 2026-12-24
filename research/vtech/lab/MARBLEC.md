# MarbleC 0.1

An intentionally small typed source language for the fixed bit CPU. The
front end tokenizes, parses, type-checks/allocates bits, builds a control
flow graph, merges identical continuations, and emits actual TEST/TGL/JMP/
HALT assembly. The assembler produces a bit-coded program image. The
runner knows only fixed wires and local retained bits. No high-level
statement is evaluated at runtime.

Example (four data bits, 16 ROM words):

    u4 count = 7;
    while (count != 0) {
      count--;
    }
    halt();

This program compiles to nine words. The eight-word CPU deliberately rejects
it. Variables have explicit width bit/u4/u8; overflow wraps modulo width.
All declarations occur before statements and allocate fixed contiguous
storage; initializer literals are the load image, not a hidden runtime
operation. Assignments are constants; flip requires bit. Supports ++/--,
if/else, while, halt, Boolean conditions with short-circuit &&/||/!, and
comparison of typed variables to representable constants. No implicit
integer widths, calls, pointers, dynamic allocation, external C ABI,
arbitrary expressions or unbounded RAM. Future extensions must lower to
the same explicit hardware contracts. A static allocation or ROM overflow
is a compile error, not an excuse to invent an operation.

The example compiler emits an actual 128-word program for tic-tac-toe,
independently of the hand-coded 127-word assembly, with the same 27
allocated data bits in the 32-bit, 128-word machine. It uses the same
fixed network (165,760 ideal S/L sites); on the same 733 move requests it
executes 8,227,660 primitive crossings, up to 30,610 per move. The manual
assembly used 8,636,404 total and max 43,168; this is a measured comparison
on the matched finite test stream, not a universal speed claim. 12,292
instruction boundaries compare against an independently evaluated
instruction reference. Every terminal call agrees with the independent
tic-tac-toe oracle, and the entire auxiliary state is canonical. The
physical selector is still only an explicit ideal input interface.

Reproduce:
    node research/vtech/lab/test-marblec.mjs
    node research/vtech/lab/test-cpu-game.mjs shared-alu --marblec
    npm run build

816 test cases across increment, decrement countdown, conditionals,
exhaustive four-bit constants, assignments, equality/inequality, and
invalid syntax/type/width rejection. The browser uses the real fixed
16-word switch network, allows editing source, shows generated assembly,
and steps by actual primitive crossing or completed instruction. 390 and
1440 viewport tests passed compilation, distinct input programs and
capacity rejection. No claim of stock physical layout, or Lean proof of
the compiler yet.

## Unified workbench (Marbly)

The assembly language is named **Marbly** (module assemblyc.mjs is a
compatibility filename). Editable assembly is assembled independently of
MarbleC; loading an edit clears the source variable mapping. ROM is a
validated fixed-length bit image, loaded directly into retained switches.
The UI displays the same fixed-wire SHA-256, live local crossings, and
the conditional VTech routing backend. Every original destination is
checked through explicit merge trees. Export is compressed by segment,
never expanded into the huge number of occupied cells. Physical UMC
is intentionally disabled. See ../layout-proof/README.md for the Lean
centreline theorem and precise unresolved mechanical obligations.

## Top-down transport inspection and cell stepping

The workbench indexes the actual exported **conditional** lattice plan.
Unique x port columns and z lanes permit cell lookup in a bounded set of
candidate routes; a local 17×17 elevation slice is rendered without
allocating a dense array. Each occupied square names its owning leaf
transport segment or module port. The actual observed S/L outlet
selects the lowered route, including explicit passive merge chains;
the final input is verified against the switch's fixed successor.
An optional transport execution mode prevents the next switch from
crossing until the compressed transport cursor has reached its endpoint.
Cell stepping and forward skip are distinct from primitive crossing;
the latter skip advances the declared virtual route, not a physics claim.
Unmodeled switch/merge interiors are explicit boundary gaps. No fake
local geometry or physical collision. Both 390px and 1440px tests pass
the cell increment/gating controls.

### Explicit hardware and assembly budgets

The workbench now selects 2, 4, 8 or 16 ROM words before compiling, with
four data bits in each case. Selecting another size resets the machine
and invalidates any older assembly; changing the program never changes
the fixed wiring for that size. Failed compilation leaves execution and
export disabled, rather than showing a stale circuit as a successful load.

| ROM words | Ideal S/L sites | Passive mergers | Routed connections | Centreline extent in cells (x, y, z) |
|---:|---:|---:|---:|---:|
| 2 | 224 | 223 | 896 | 8,968 × 13,405 × 3,585 |
| 4 | 400 | 399 | 1,600 | 16,008 × 23,869 × 6,401 |
| 8 | 944 | 943 | 3,776 | 37,768 × 56,317 × 15,105 |
| 16 | 2,800 | 2,799 | 11,200 | 112,008 × 167,293 × 44,801 |

These are **conditional centreline envelopes**, intentionally unoptimized,
not tray or stock-part bills of materials. The 2-word CPU is the smallest
target for physical realization; even it needs substantial placement and
routing optimization. The board box is entered in integer cells.
Passing that box check establishes only centreline extent, not clearance
or actual stock fit. Physical execution remains blocked for every size.

The browser test `test-capacity-ui.mjs` checks four selected hardware
sizes, compile rejection, stable wire fingerprint across two programs,
actual local switch execution, independent board extent and the persistent
physical gate at both 390px and 1440px. The original pane and cell-clock
browser tests also pass. No hidden fallback to ideal execution.

### Interactive game front page

The VTech branch home opens the programmable game workbench. The visible
128-word Marbly listing is the assembled output of the MarbleC game.
Press **Compile Marbly → UMC** to assemble the labels and operands, load
the actual fixed 32-bit/128-word shared-ALU CPU ROM, and build the maps.
The same CPU topology executes all moves and reads only input latches set
at the stopped boundary. Board evaluation and turn changes are performed
by the ROM program, not by UI logic. An occupied square still reaches the
CPU. Physical latch and switch contracts remain open.

The first canvas shows all 165,760 retained switch sites, one indexed
pixel per site. Sparse per-crossing writes and dirty-row uploads update
its bit state; a separate amber overlay locates the next entrance. Zoom
and follow are visual only. Single-step, one-second crossings, accelerated
batches and one-instruction controls all call the same local transition.

The second canvas is the **exact top projection of the conditional depth-lane
layout**, not an invented picture of stock rails. The compact lowering
implements the same port spacing, module order, merger tree and route IDs
as `lowerToLattice`. Its 663,040 explicit routes require integer arrays
proportional to route count rather than enumerating trillions of cells.
A difference-array raster accumulates all projected segments; the amber
overlay shows the last switch output's chain of fixed transport connections.
The physical estimate is deliberately unoptimized (6,630,408 × 9,939,069 ×
2,652,161 cells). This is a centreline construction, not a stock fit,
physical path timing, or collision certificate.

`node research/vtech/lab/test-compact-top.mjs` checks the compact plan
against every route and merge chain of the 2-, 4- and 8-word full plans,
then all individual output destinations on the game CPU. The root-entry
browser test `test-game-workbench-ui.mjs` checks compile, map, one crossing,
one instruction, speed changes, invalid moves, X win and reset at both
390px and 1440px. Prior independent game receipt: 733 move requests,
12,292 instruction boundaries and 8,227,660 primitive crossings.

### Watching a connection without skipping computation

The opening centre move of the compiled game needs 12,988 separate
switch crossings; the repeated occupied-centre request needs 5,818.
One crossing per second therefore takes over three hours for the opening.
The workbench adds a short, compressed-time **Watch one connection** mode,
with **Finish connection** and **Finish move**. Each watched crossing first
executes the local switch exactly once, then gates the next primitive and
the board checkpoint until its planned connection is finished. The
projected cursor follows the exact seven integer-cell segments of each
depth-lane route, with separate elevation readout and zoomed connection
projection. At a merger the internal geometry is an unresolved boundary,
not an interpolated fictitious path. Time compression is per segment,
not physical simulation. Faster playback still executes every crossing;
only rendering is sampled.

The user tap sets the four input latches and starts the semantic token at
PC 0; the HALT-to-next-launch path is an explicit host boundary, not a
claimed physical recirculation. Browser tests compare complete retained-bit
SHA-256, crossing counts and decoded checkpoint after watched/fast opening
and occupied-square requests, including pause and no premature crossing.
The compact segment reconstruction is checked against all full plans for
2-, 4-, and 8-word machines. No change to game CPU, program or physical
qualification.

### Crossing integrity across playback modes

An independent browser test attaches to the real workbench CPU's step
method, evaluates each expected local transition using only a separate
store and the fixed wire array, checks the event and crossing counter,
and verifies the full store at every completed move. The host input
boundary is checked against the expected four paired latch updates.
The eight-move test runs at 256/2048/16384 crossings per frame, single
step, and gated connection watch, on 390px and 1440px viewports.
All ten runs performed the same 125,024 crossings, totaling
1,250,240 checked local transitions; exact trace SHA-256 and final
state SHA-256 match. No shortcut across switches was found. This is
a tested semantic execution property, not a physical travel guarantee.
`test-game-crossing-integrity.mjs` and `game-crossing-integrity.jsonl`
preserve the reproducible audit.

### Finite game-ROM contract

The exact emitted 128-word bit image is decoded independently and
executed by a separate four-opcode ISA interpreter for all 4,520
reachable nonterminal board states × 9 allowed input squares × 2
incoming occupied-error flag values. All 81,360 complete data words
match a game-rule oracle, and every instruction address is reached.
This is exhaustive **ISA-level** coverage of the playable domain,
not exhaustive primitive or physics coverage. Five longest-ISA samples
(one per outcome class) additionally execute on the actual fixed S/L
CPU and agree. Run `node test-game-rom-contract.mjs`.

The source's input-selector precondition matters: valid input codes
are 0–8, and no new move is permitted after a terminal game state.
The workbench enforces this host boundary. Raw ROM codes 9–15 alias
square 8; a future physical selector must enforce the same domain or
the ROM must be redesigned. Do not claim raw-ROM rejection of invalid
codes.

An additional long browser fixture uses square requests
[1,0,5,2,6,3,7,7,4] (zero-based row-major). Run
`test-game-crossing-integrity.mjs --long`; at 390px, watched/pause/resume/
Finish move and fast execution match every event and complete state over
169,668 crossings each. The final move clears the previous occupied flag,
takes 35,578 crossings and reaches data word 2,112,226. Receipt:
game-long-crossing-receipt.jsonl. These checks complement the prior
eight-move, ten-run browser audit.
