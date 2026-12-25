# Gate 1A — Marbly-8 named execution and structural proof progress

**Gate 1A is open.** The owner reaffirmed on 24 December at 21:13 Rio:
uniform all-16 instruction correctness/progress and native refinement,
not just a checked program, plus a full clean integrated audit. No 1B,
Gate 2 or later work is part of this snapshot.

## L3: shared component bodies

* [Flag word](../../prior-art/RegisterFlagWord.lean), [arithmetic and
  comparison specification](../../prior-art/RegisterFlagWordSpec.lean),
  [typed module](../../prior-art/RegisterFlagWordTyped.lean),
  [native proof](../../prior-art/RegisterFlagWordNative.lean) and
  [framed external access](../../prior-art/RegisterFlagWordAccessNative.lean)
  cover the actual 364-site/digit A/B shared region: add, subtract,
  AND/OR/XOR, equality, unsigned compare and one-bit shifts in both
  directions. Both directions coexist in one fixed static graph.
  20,460 exhaustive bounded cases / 14,672,088 ideal crossings; 350
  mixed native calls / 286,888 crossings; exact 4,006,160 exported
  integers at JS widths 1–24. Broken reverse carry/shift continuation
  and merged Boolean completion reject.
* [CallMuxTyped](../../prior-art/CallMuxTyped.lean) proves the actual
  one-output caller-return bank for any fixed write target and caller
  count; [ReadMux](../../prior-art/ReadMux.lean) proves a two-bank
  read caller-return first exit in its direct fixed graph. A general
  actual CPU composition with *active* ancestor marks and noncontiguous
  projections remains open.
* [SharedRAM8Check](../../prior-art/SharedRAM8Check.lean) and
  [SharedRAM8Ready](../../prior-art/SharedRAM8Ready.lean) check exact
  retained B state and bounded serial 16×8 memory without hidden host
  copying. [CPU RAM projection](../../prior-art/Marbly8RAMProjection.lean)
  proves equality of the actual 23,424 mapped RAM wires and all ten
  internal entries, and refines accepted CPU LOAD/STORE receipts.
  The representative 10,168-event STORE and 6,136-event LOAD are
  validated; general structural CPU RAM progress is still open.

## L4: actual fixed ROM CPU

The [runtime source](https://github.com/pauloabelha/umc/tree/bd75b08af2a72849e4d1342ca9477c4582770640/research/vtech/lab)
builds one fixed 37,568-site, 112,704-wire circuit independent of ROM
image. Four physical 8-bit registers, 16 retained ROM instruction slots,
16 words ×8 bits RAM; PC is the actual control marble entry position.
This retained-ROM interpreter still fetches and decodes through actual
reader paths; it does not claim zero fetch work.

The [named Fibonacci program](https://github.com/pauloabelha/umc/blob/bd75b08af2a72849e4d1342ca9477c4582770640/research/vtech/lab/programs/fibonacci.marbly)
actually executes 57 instructions, 133,420 primitive visits, obtains
B=89, stores in address13, clears B, loads back, halts genuinely.
Final A55 B89 C55 D0. All full retained state transitions are checked.

[Marbly8Checked](../../prior-art/Marbly8Checked.lean) includes
instruction_honesty, instruction_native, chain_sound,
fibonacci_check_sound and fibonacci_native_from_rest. The independently
regenerated actual 57 connected receipts are accepted by the final
Lean executable; the checker theorems are kernel checked, not a
specialized giant decide proof. The named checker binds nonempty exact
ROM, initial zero state, true HALT and final result; it validates the
exact canonical ready templates including caller bank wiring and all
ROM cells. Capacity/fault is distinguished and not falsely called
successful HALT. Nonempty-chain acceptance, altered initial/result/ROM,
phantom active marker and overflow submitted as success all reject.

Independent review covered 8,704 opcode/argument/PC0-or-15 cases,
23,276,276 actual visits and all 3,584 capacity faults, plus independent
named-chain replay. A second randomized test ran 2,969 instruction
cases; ten native whole-program schedules matched every checkpoint.
[Review history and regressions](evidence/gate1/cpu/review/AUDIT.md)
preserve the actual earlier failures and their verified fixes.

[Structural HALT](../../prior-art/Marbly8Halt.lean) is the first
uniform proof on the actual graph: arbitrary full retained state whose
four real opcode-reader slices are locally ready and zero, correct
length, 32 visits, actual first CPU checkpoint HALT, unchanged all
retained bits and all native schedules with 224 charged contacts.
All 16 PC paths validated and wrong wire/path rejected. Deriving these
hypotheses from arbitrary canonical image and analogous body proofs
for the other 15 opcodes are explicit remaining obligations.
[Checkpoint composition](../../prior-art/CPUCheckpointSegment.lean)
is a general supporting theorem to avoid treating callee exit as a
CPU checkpoint.

## L1: named UMC-Fast and Zoom

Named-program Fast is deliberately limited: validate the pinned
artifact hashes, warm up by actual native execution, cache full matched
cursor, retained store, residual native helper stages and exact debt.
The cache refuses unknown or mutated state/artifact. Each step only
applies the checked next snapshot, and Zoom is a non-mutating literal
replay from that state. Root reproduced all 57 steps, 56 nonzero
residual source checkpoints, 171 alternate schedules and 400,260
literal Zoom visits, with exact aggregate 898,314 executed contacts
+35,626 ending debt =933,940 charged from rest. A new generic CPU Fast
theorem is not implied. Device timing is a microbenchmark, not physical
clock rate. [Runtime documentation](evidence/gate1/cpu/MARBLY8.md).

## Integrated acceptance

The current integrated proof validation is 261 Lake jobs, 317 locked
source files, 6,095 theorem declarations, 116 audited native dependency
checks. Standard axioms only; no sorry. This is incremental after an
earlier clean foundation build, not the final clean Gate 1A audit.
[Build receipt](evidence/gate1/cpu-261-receipt.txt). The large generated
JSON graph/receipts are not tracked; regenerate from the pinned lab and
compare all four immutable SHA-256 values. The named entire chain and
CPU RAM receipts were independently checked on those bytes.

The remaining work is exactly the uniform CPU instruction/body/caller
proof and direct native adapter composition for all 16 supported
opcodes, then the final clean build. Do not open Gate 1B or later.

The complete root [Gate 1A snapshot replay](evidence/gate1/cpu-261-reproduction.txt)
also passed, regenerating exact word and RAM exports, immutable CPU
artifact hashes, independent negative fixtures and the positive named
Fibonacci chain, both CPU RAM projections, and all 16 structural HALT
paths. Run bash prior-art/replay-gate1a.sh with the pinned laboratory.
This is snapshot acceptance, not final uniform Gate 1A closure.
