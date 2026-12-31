# Fixed Wiring Edition · editorial record

The source for this revision is the December 28 ReportLab edition and its executable inputs, starting at Git revision 4abacd66342141f2e424cad7db5fbe5e43b92794. The previous PDF is a check on coverage and links only. The builds have separate source directories and the public PDF path stays fixed.

## Argument and first uses

The terms on each line enter in reading order. The numbered chapters develop the argument. The optional notes give exact conditions and costs. Exercises use grades 1 (follow), 2 (explain) and 3 (derive or challenge). Answers refer back to their questions.

| Chapter | Question and resolution | Vocabulary in order |
| --- | --- | --- |
| 1. The one-bit loop | The circuit writes an alternating sequence of zeros and ones. Which part of the output history can be recovered from the rocker? | output string, rocker, state, inlet, outlet, lap, parity, bit, finite-state machine, Component, Wheel, Bit, track, return |
| 2. The two-bit loop | Let a second rocker count pairs. Observe only at returns. Four possible records still forget the quotient. | low bit A, high bit B, word BA, binary, wraparound, modulo, invariant |
| 3. Increment | Cut the returns and let the exit distinguish a completed request from a wrap. | request, INC, carry, Overflow, cost |
| 4. Decrement | Reverse which digit propagates a change. Show where a missing unit goes. | DEC, borrow, Underflow |
| 5. The empty machine | Give the last ticket away. Try both obvious returns and prove why the same visible state requires incompatible continuations. Bound the next sale along a path of alternating rockers. | Decremented, Zero, DECJZ, Merge, fixed wiring |
| 6. Waiting | A detour cannot certify that work finished. Bind two releases to a helper’s actual return, separating the marbles by material. | helper B, control C, barrel, release, magnetic sorter |
| 7. The Shared Bit and the RF-bit | Preserve the job across a join. Count arrivals in cups after reversing requests. Use two data poses to preserve a digit through a read. | phase, data rocker D, Branch S, Blind L, Shared Bit, contact, readiness, Abelian, READ, FLIP, parity encoding |
| 8. DECJZ | Read before changing either digit with two RF-bits. Compare with subtracting and repairing using two Shared Bits. Check the wrong route even when the final answer agrees. | Shared Bit, public exit, simulation tick, observed path |
| 9. The shared counter | Carry and borrow must leave by different paths. Use equal copies, then mark repairs. Compare four and six switches. | pair UV, paths P and Q, repair flag R, store |
| 10. Programs | Read despite a destructive flip. Work through a branch, two gates, a loop and addition. Test the other programs by exercises. | variable, address, MarbleC, compiler, Marbly, instruction, TEST, TGL, JMP, HALT, gate, branch, loop guard, unsigned word |
| 11. Universality | What must grow? Distinguish the counter argument from the two verified tape constructions. Prove both directions for direct compilation. Apply the edge duplicator to replace any Shared Bit with three RF-bits. Identify the hidden writer from the decoded tape with the input data and wiring held fixed. | unbounded counter, encoding, tape, head, configuration, site, terminal, interpreter, tag system, program inscription, output codes |
| 12. From proof to plastic | Distinguish executable wiring tests from the paper proof of replacement, the original Lean results and the five accounts of a run. | cursor, checkpoint, schedule, coverage, physical qualification |

## Where the previous pages went

A = Parts and geometry. B = Program traces. C = Wiring tables. D = Answers. E = Sources. Index entries and page links are computed after pagination.

| Old page | New location and treatment |
| --- | --- |
| 01 | Illustrated cover with links to Chapter 1, the contents and the interactive model. |
| 02 | 5, last ticket. Two-ticket question in 5 and D. |
| 03 | Linked contents and alphabetical index. |
| 04 | 1 and A, lift and track dimensions. |
| 05 | 1 and A, component composition and local rule table. |
| 06 | 1, both poses and local transition table. |
| 07 | 1, both loops and lap table. |
| 08 | 2, four returns and the intermediate word. |
| 09 | 3, INC routes and exits. |
| 10 | 4, DEC routes and underflow. |
| 11 | 5, failed repairs and required outcomes. |
| 12 | 5, two histories at the merge. |
| 13 | 6, mixed-pair barrel rule. |
| 14 | 6, two releases and waiting. |
| 15 | 6, routing by material. |
| 16 | 6 and A, M-56 receivers and manuals. |
| 17 | 6, successive arrivals and all five experimental counts. |
| 18 | 7, two phase rockers. |
| 19 | 7 and C, twelve contacts in one possible order. |
| 20 | 7, two entrances and four cases. |
| 21 | 8, checked DECJZ connections. |
| 22 | 8, four requests and the longer run. |
| 23 | 7 and C, complete internal routing. |
| 24 | 10, reversible read and instruction rules. |
| 25 | 10 and B, flip and frame witness. |
| 26 | 10, bounded loop and tested addresses. |
| 27 | B, loop listing and checkpoints. |
| 28 | 10, B and D, NOT exercise and tree. |
| 29 | B, NOT run. |
| 30 | 10, AND decision and truth table. |
| 31 | B, AND run. |
| 32 | 10, OR decision and truth table. |
| 33 | B, OR run. |
| 34 | 10, B and D, NAND exercise and tree. |
| 35 | B, NAND run. |
| 36 | 10, IF and two bells. |
| 37 | B, IF run. |
| 38 | 10, addition invariant. |
| 39 | B, addition run. |
| 40 | 10, dedicated adder and residual word. |
| 41 | 10, B and D, forward jump. |
| 42 | B, jump run. |
| 43 | 10, B and D, four-bit INC. |
| 44 | B, INC run. |
| 45 | 10, B and D, programmed guard. |
| 46 | B, DECJZ run. |
| 47 | 9, paired paths. |
| 48 | 9, repair flag and all four flag transitions. |
| 49 | 9, contracted wiring and two operations. |
| 50 | 11, prime packing and restoration. |
| 51 | 11, two universality statements, proofs and the two writers on one finite strip. |
| 52 | 12, five views. |
| 53 | 12 and B, first eight visits, address decoding. |
| 54 | 12, fresh and repeated runs. |
| 55 | D and worked arguments, original predictions. |
| 56 | E, annotated reading and proof sources. |
| 57 | 9 and C, six-switch table. |
| 58 | 9 and C, four-switch table. |
| 59 | 10, B and D, programmed DEC. |
| 60 | 8, release times, signed grid and false successes. |
| 61 | 7, two-barrel circuit, checked contacts and link. |
