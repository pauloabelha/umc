# Two return tracks and a signal cup

Run `python3 replay.py` and `python3 binary.py` here with Python 3.10 or newer. No external libraries or network access are used. The parent [check script](../check.sh) also runs Lean and compares all emitted rows and receipts. Passing `--write` to a Python runner recreates its compressed fixture. The check compares decompressed JSON to avoid dependence on zlib versions.

## Follow one marble

Start on A with both arms blank. An uninterrupted call writes one on the left stack, returns to A, restores the stack and goes to the cup. Catch the marble on that first return and move it to B. It writes another one, moves back and returns to B. Move it to A. The read bit is one, so the return is to B. Seeing a different entrance is the signal.

There are two ways to try the same plant. With the return leads connected to the marked pads, `run` can pass a mark or pause there, conserving all bits. In the second assembly a plug takes the returned mark, compares it with one bit of its own and routes to the other entrance on a match. A mismatch goes to WIN. The plug implements a particular allowed intervention. It has no access to tape or machine state. The attached circuit runs autonomously after its initial release.

The replay also loads a second board with a pair of little programs. Set the two nearest right-hand seed bits to `p,x`. Program zero signals on zero and program one signals on one. On mismatch the head shuttles between the same two cells. Both the repeated full configuration and the unchanged wire list are checked. The program and data are a minimal demonstration of selection, with no universality claim for this finite board.

## What the files contain

- [Export.lean](Export.lean) evaluates the 81 tile rows, 96 controller rows of `Cocke.Examples.writer true` and ten marker triples and initial values in [contracts.txt](contracts.txt).
- [switchboard.py](switchboard.py) builds the netlist from a binary machine table. Only its `run` function is required to advance a flat graph.
- [replay.py](replay.py) checks the contracts against actual switch visits. It also checks all four masks at halting times zero, one and two, probes full resets from both inlets, compares ongoing tape runs with a sparse signed-tape oracle, tests finite exhaustion and deletes a wire. See [results.txt](results.txt).
- [binary.py](binary.py) replaces joins by restoring S/L pads. It checks the projection of **every** old outlet through the new graph and compares complete executed traces and final images. See [binary-results.txt](binary-results.txt).
- [writer.json.gz](writer.json.gz) and [writer-binary.json.gz](writer-binary.json.gz) are the player-equipped example, before and after the fan-in conversion. The two sealed boards are regenerated in the checks.

The logical block diagram and row costs are in [BOUNDARIES.pdf](../BOUNDARIES.pdf), Section 7. The source circuit is [BoundaryLocal.lean](../../BoundaryLocal.lean). A finite arm of depth `d` includes the sentinel. An attempt to leave the allocated arm is EXHAUSTED. It is never WIN or a successful reset. A finite trace matches the infinite arm only while all its required visits fit.

## Decode or implement the netlist

Inside each gzip file is UTF-8 JSON. `initial[i]` is the initial bit of switch `i`. Pin `2i` is S and pin `2i+1` is L. For a visit at pin `p`, read `i = p // 2` and the old bit. Take outlet 2 on L or the old bit on S, flip the bit, then follow `wires[i][outlet]`. Integers name the next pin. String destinations name local terminal sockets. The simulated state consists of the pin and bit array. `gates` contains the two public S pins. Hitting such a pin after positive travel is a possible stop before its switch flips. `labels` is diagnostic information on table entry pins. Only the dedicated marked pads are public. Some private roots may also be reached during shared dispatch.

`blocks` lists signed position, role, first bit index and data width. Blocks are contiguous in increasing array order. Auxiliary switches follow each field. Hub and optional player occupy the middle region, negative positions point left and positive positions right. In order of increasing bit significance the hub contains phase, read, then the control state. Tile values are `live + 4*seed`. Free, zero and one use codes 0, 1 and 2. The physical rule only ever reads one switch. Its static choice of outlet carries all messages.

| Port group | Names | Destination |
|---|---|---|
| External | gate0, gate1 | Hub A or B |
| Request | push0, push1, pop, reset | One tile outward |
| Reply | pushed, empty, bit0, bit1, restored | One tile inward |
| Hub reply | L or R followed by a reply name | Private input to hub |
| Return | gate0 or gate1 | Same marked pad, or the corresponding plug input |
| Socket | z, WIN, EXHAUSTED, FAULT | Completion, halt signal, lack of space, wiring error |

Each bit has one data switch and a bank of ten-switch flags. Tests of the same data bit share the switch. An instruction first sets its own flag via L. The data switch branches on the old bit. Each marker on that branch either passes the test or clears and dispatches. The short internal addresses and five external outlet codes are from [Flag.lean](../../../research/shared-toggle/universality/Flag.lean). Per-bit packs share identical suffixes. A public landing pad is a separate fresh S with both outputs wired to its own L. This extra visit prevents a private scan from accidentally supplying a public stop.

## Integer routing certificate

This is a combinatorial routing layout with ideal sockets, powered vertical transport and one token. It can be generated directly from the netlist by `geometry`. It does not model a ball's speed or a solid part's volume.

Let `w` be the largest switch count in a region, `D=6w+4` and `p` the signed region. Use pitch `D`. Switch `a` within a region has two input and three output sockets in distinct columns `pD+6a+[0,1,2,3,4]` at y=z=0. The last four region columns are local terminal sockets. For source outlet `j` route from its column `x` to the target column `t` at level

$$H=1+3w(p\bmod 3)+3a+j.$$

Climb at `(x,0)`, take a unit step to y=1, go horizontally to the target column, return to y=0 and descend. Shared descending columns only merge arrivals bound for the same pin. The bit element and its socket adapters lie below the routing plane. Use a directed join at each merger. In the binary board no socket receives more than two wires. At a fixed height, source regions are at least three apart and every wire spans at most one neighbour. The interval checker verifies disjoint spans, unique source columns, separate input columns and distinct entry heights. Taller and wider boards can repeat the same regions. The uniform bound for a fixed controller is obtained by using a pitch large enough for both interior and end modules.

The binary player fixture uses 8,592 switches, 25,776 directed wires, a pitch of 11,464 grid units and maximum height 17,190. Its longest route between switches or sockets is 41,676 grid edges. `total_walk` sums each wire once, including shared descents. It is neither the physical track length after merging nor the distance of an executed run. The large costs make this an existence construction.

## What would falsify a physical tile

First build a single tile and a source/sink fixture. Load a live zero above a seed one, then try a pop returning empty, followed by a restore. Repeat with an empty live symbol above a nonempty seed, and with a live tail longer than the seed. Check all 81 rows separately before linking two tiles. Require the correct unique outlet, new live field, preserved seed, every flag clear and no unintended pad crossing. Repeat the checks after reversing the order of tests. The critical case sends a reset through a free live tile with an occupied seed. A stop there falsifies the proposed implementation. A physical timing threshold requires measured transport data. No such trial or contact simulation is reported here.
