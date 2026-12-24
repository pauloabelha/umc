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
