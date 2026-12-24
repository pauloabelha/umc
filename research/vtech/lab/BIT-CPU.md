# Programmable bit CPU: evidence and the next architectural problem

The current four-data-bit prototype has eight **10-bit program words** and
separate program/data memory (a small Harvard-style machine, not yet a
Von Neumann writable instruction store). All versions have the same four
instruction semantics:

| instruction | effect |
| --- | --- |
| HALT | exit |
| JMP target | change program counter to target |
| TEST bit, zero, one | read bit, branch, restore bit |
| TGL bit, zero, one | branch according to old bit, flip bit |

The assembler resolves labels and produces a ROM inscription. The wire table
is built solely from the architecture sizes; it does not depend on the
program. Loading only changes the appropriate paired retained switch bits.
Runtime crossSL is shared with the hardwired game: read one local bit, flip
it, follow one fixed destination. The program counter is the marble's
instruction-entry location. No instruction interpreter, arithmetic function,
program object, source table, or result oracle is consulted by the runner.

## Architecture costs (four data bits, eight instruction words)

| variant | ideal S/L sites | wired destinations | worst crossings in exhaustive instruction checks |
| --- | ---: | ---: | ---: |
| replicated data readers | 3,040 | 9,120 | 428 |
| caller-return memory | 1,632 | 4,896 | 268 |
| shared ALU, saved PC | 944 | 2,832 | 202 |
| shared ALU and address/jump decoder | 1,906 | 5,718 | 1,926 |

Each of the four passed 131,236 checked instruction boundaries, including
every opcode/address/branch target combination at every PC with every
4-bit value. Every checked boundary compares the full canonical underlying
switch image (including helpers), not just visible register values. A broken
entry route fails the reference comparison. The same fixed wire table runs
increment, decrement, test/clear and jump.

The caller-return variant replaces synchronized reader replication in data
memory with two one-hot caller marker banks. A shared bit is destructively
read, its old value chooses one bank, a scan identifies the marked caller,
false marks are restored, the chosen mark and its twin are cleared, and a
TEST restores the shared bit while TGL does not. A second such bank retains
the caller PC across common ALU execution. The shared decoder copies
program fields into zero scratch bits, then consumes and clears those bits
on traversing a common decoder. These choices yield different area/latency
tradeoffs; none is a lower bound.

## Tic-tac-toe compiled for the same ISA

The compiler generates 127 assembly instructions (128-word machine,
32 retained data bits, including board, turn, external input and output status).
Input is a four-bit external selector. Internally, every operation, check of
legality, write, win test, draw test and turn switch executes the very same
local S/L rule. Reentry sets only the four paired input latches and parks the
token at PC0 after an actual HALT; it does not clear board, turn, auxiliary
marks, or output. That external adapter is an explicit **ideal interface**,
not a demonstrated stock mechanical latch. A terminal result requires
external reset before starting a new game.

The two large architectures ran the same 733 deterministic move requests;
11,955 instruction boundaries compared with an independent instruction
reference, and each completed call compared against an independent game
oracle plus the full canonical retained switch image. Results:

| variant | S/L sites | total crossings (matched requests) | max crossings per move |
| --- | ---: | ---: | ---: |
| shared ALU | 165,760 | 8,636,404 | 43,168 |
| shared ALU + common decoder | 57,680 | 154,893,976 | 764,224 |

The common decoder uses 65% fewer sites but roughly 18 times the total
crossings. Do not advertise this as a free efficiency win. The hardwired
558-site tic-tac-toe remains the useful size/speed contender. The advantage
of the programmable construction is that another program fits the same
hardware without changing the wires. The next bottleneck is linear
caller-return scans and program field transfer: develop a hierarchical
return protocol and measure both sites and visits, not just one of them.

This is executable ideal local-transition evidence, not a Lean universality
theorem, a physical placement, or stock VTech validation. The small 4-bit
web inspector shows the identical fixed ideal network and its actual
primitive trace. CPU game assembly is available as executable source, not
yet exposed as a giant 3D game layout.

## Reproduce

From repository root (Node 24):

    node research/vtech/lab/test-bit-cpu.mjs
    node research/vtech/lab/test-tic-tac-toe.mjs
    node research/vtech/lab/test-cpu-game.mjs shared-alu
    node research/vtech/lab/test-cpu-game.mjs shared-decode
    npm run build

The browser UI test uses a Vite preview on 4294 with CHROMIUM_EXECUTABLE set;
run test-bit-cpu-ui.mjs. 390px and 1440px viewports pass with real
primitive execution, instruction step, program reload, and terminal output.
The public-facing branch remains VTech preview, not production/main.
