# Marbly-8 Gate 1A: a checked named vertical slice

Status: the actual named Fibonacci program, with RAM round trip and
conditional native VTech-Net refinement, is complete. General uniform
ISA simulation/progress and accelerated dual-face CPU are **open**. No
stock VTech geometry or physical placement is claimed. Gate 1B (32-bit
CPU/scalable memory) is not started by these files.

## Hardware and ISA

One control token, fixed wiring independent of ROM image. 37,568 ideal
S/L sites (112,704 wires), 7,808 sites in the actual 16×8 serial RAM,
physical A/B state in the existing 364-site/digit flag ALU, C/D as
16-site RegisterCells. No exterior duplicate B storage; all RAM read
and write ports reach the same actual B cells used by ALU. PC is the
marble's location at one of 16 real instruction entry rails. Instructions
are 12-bit Harvard ROM words, 4-bit opcode and 8-bit operand. ROM reader
copies are explicit, immutable and synchronized when the image is loaded.
The circuit is the same for every assembled program.

| Code | Mnemonic | Meaning |
|---|---|---|
|0|HALT|terminal success (-2)|
|1|JMP t|branch to ROM location t|
|2|MOVCB|C←B|
|3|ADD|B←(A+B) mod 256; actual carry emerges and both rails continue|
|4|MOVAC|A←C|
|5|DECD|D←(D−1) mod 256; real read/restore/write borrow chain|
|6|JNZD t|read D bits until a nonzero bit; branch to t if any|
|7|LDID b|D←ROM byte|
|8|LDIB b|B←ROM byte|
|9|LDIA b|A←ROM byte|
|10|LOAD a|B←RAM[a]; real retained address set from ROM operand|
|11|STORE a|RAM[a]←B; real retained address set from ROM operand|
|12|MOVBC|B←C|
|13|MOVCA|C←A|
|14|SUB|B←(B−A) mod 256; actual borrow emerges and both rails continue|
|15|MOVDB|D←B|

Ordinary fallthrough from last ROM slot returns capacity/fault (-3), not
HALT; a valid final-slot jump or taken branch can continue. Raw operand
fields of JMP/JNZD and RAM instructions use their low nibble. The small
text assembler enforces in-range branch and RAM operands; all LD byte
operands 0..255 allowed. Uniform successful certificate domain excludes
capacity/fault. This is the deliberately small vertical-slice ISA; not
a general 8-bit load-store compiler, no dynamic RAM address or general
conditional flags yet. It doesn't claim bubble sort or a writable
stored-program Von Neumann machine.

## Evidence exactly

Program `programs/fibonacci.marbly` is assembled and loaded into the
same graph. Starts at PC0, A/B/C/D zero, zero RAM and address0, executes
57 instructions: initializes A=0 B=1 D=10; real loop saves B in C, adds
A into B, moves C to A, decrements D, branches on actual D bits; stores
B=89 into RAM13, clears B, reloads RAM13, then actual HALT. Final A55
B89 C55 D0, address13 and memory[13]=89, all other words zero.

Independent JS reference and actual local route execution: 2,880
opcode × slot × edge/random-state checks; 32 final-slot cases, including
27 explicit capacity faults; 57 program boundaries. 7,813,872 total
primitive visits. Check every full state bit, not just observed regs.
Ten independent full native schedule executions (1,334,200 actual leaf
visits), plus 32 randomized per-instruction native zooms across all ISA
operations (116,508 leaf visits). Actual helper state preserved across
instructions. Native schedule aggregate 9,443,676 raw +83,559 final debt
=9,339,400 charge +187,835 initial debt. Broken branch/entry, incorrect
trace/ROM/template/latch outcomes rejected. Runtime initialized from
valid supplied program/state only; no arithmetic oracle participates
in the walker.

Lean `Marbly8Checked.lean` independently describes ISA and concrete
layout; validates exact register/RAM interval locations and ROM reader
coverage/relevant internal routes, immutable generated ALU template
and all post-ROM 4/6-site caller marker templates (shape selected by
actual fixed local wiring). Each accepted receipt independently checks
full canonical initial/final vectors, next ISA state derived from
retained ROM, positive first leaf checkpoint, exact entire topology
import. `instruction_honesty`, `instruction_native`, `chain_sound`,
`native_chain`, `fibonacci_check_sound`, `fibonacci_native_from_rest`
all kernel-checked with standard axioms only, no sorry. The named
fibonacciCheck additionally binds all 16 ROM words, exact zero initial
state, 57 connected receipts, actual success terminal and exact final
output. Entire 57 receipt chain accepted executable Lean 4.24.0 in
100.7 seconds, 133,420 visits. Not a huge specialized kernel computation:
proof is soundness of the checker plus actual executable validation of
the external immutable artifact. `native_chain` preserves each actual
returned native residual instance as the next segment's input.

Additional independent RAM projection check (separate package by RAM
worker) compares all 23,424 literal RAM destinations and ten entry
ports against the general serial RAM generator after replacing old
exterior data cells with actual B caller ports. The generated metadata
`ram-projection.json` is exported for that check.

## Receipt-backed UMC-Fast and Zoom

`receipt-fast.mjs` is intentionally *not* a generic macro CPU. It accepts
only the shipped exact SHA-256 manifest of the actual Lean-validated
named graph/layout/ROM receipt data. Warmup replays every event through
real native room transitions and captures complete bits, actual stage
residue, cursor and debt at every boundary. The cache key includes the
pinned artifact identity, exact full bits, cursor, stages and debt; a
full equality check guards the hit. Unknown state or modified artifact
rejects. Each cached step applies the exact checked native next-state
snapshot and actual cost; it cannot run other programs. Same-schedule
Zoom proves exact native snapshot equality for every checkpoint, while
an independent arbitrary schedule can have different residual debt but
must match projected bits and endpoint. Zoom is a read-only copy of the
selected fast state; it does not silently replace that state with a
random residual. 56/57 source checkpoints have nonzero debt. 171 varied
schedule checkpoint zooms, 400,260 leaf visits. Final fast charge
933,940 contacts; actual selected native raw 898,314 +35,626 pending
return debt. Warmup and cached timing are local microbenchmarks, not a
claimed general speedup or real physical machine timing.

## Reproduction

Place `marbly8.mjs`, `test-marbly8.mjs`, `receipt-fast.mjs`,
`test-receipt-fast.mjs`, `receipt-manifest.json`, `programs/fibonacci.marbly`,
`append-ram.mjs`, `register-flag-logic.mjs`, `register-flag-word.mjs`,
`sl-network.mjs`, `one-barrel-net.mjs`, `register-cell.json` in the
same lab directory. The existing shared backend sources are dependencies,
not private copies in the production repository. In that directory:

    node test-marbly8.mjs certificates
    node test-receipt-fast.mjs certificates

Put `Marbly8Checked.lean` in prior-art library roots with imports
`FullImportInitialization`, `RegisterCell`, `RegisterFlagLogicData`;
run `lake build`. Then place `CheckMarbly8.lean` and negative checker
scripts as development CLIs (do not import their `main` into the library).
With `LEAN_PATH` pointing at the Lake-built `.olean` library and the
Lean 4.24 executable, from the lab directory (or adjust CLI path):

    lean --run CheckMarbly8.lean certificates/circuit.json certificates/layout.json certificates/receipts.json chain
    bash negative-checks.sh certificates

(All CLI commands assume the source `CheckMarbly8.lean` is available
and resolved via its actual location.) Recompute SHA-256 for the generated
4 artifacts and compare to receipt-manifest.json; original large JSON
files are not committed. Generated sizes 655,399, 129,899, 17,195,898,
609 bytes respectively. Native snapshots are regenerated from actual
roomTravel, not committed as a result oracle.

## Remaining structural theorem (not closed)

Completeness/progress for arbitrary legal ROM/register/RAM states has
not been proved. The uniform target is: for every canonical state of
this *same* fixed graph, at a successful supported PC, the literal
first-next trace exists, is finite and yields exactly the ISA step and
canonical full state (or explicitly separate capacity). The current
checker establishes that theorem only conditioned on an accepted
concrete receipt; it has no completeness theorem for arbitrary inputs.
To close uniformly without weakening scope: emit a typed construction
certificate from this JS generator, tie every leaf/port of ROM decode,
callers, shared register circuits and RAM to its proof-side generator;
prove recursive fixed ROM decoder/restore, generic multi-result
caller-return composition (single-writer and read-marker cores already
proved), lift parameterized ALU and serial RAM contracts to their actual
retargeted ports, then prove MOV/LDI/DECD/JNZD by bit induction and
compose a per-op dispatch proof using exact PC-entry boundary labels.
Only then build a generic accelerated CPU state machine, not a larger
cache pretending to be a theorem. Gate1B and later compiler/transformer
work should wait for that explicit decision.
