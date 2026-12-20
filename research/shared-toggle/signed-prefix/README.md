# Finite signed tape replay from the checked fixed-wire cell

Build with Lean 4.24.0. From a clean checkout run
`../minsky-cell-lean/check.sh` and `../fixed-neighbor/check.sh` from
their respective directories first, then `bash check.sh` here.
The incremental audit is in `audit.txt`. Its reported theorem
dependencies are exactly Lean's standard `propext` and `Quot.sound`:
no native evaluator/compiler trust, classical choice, or unfinished proof.

## What is proved

- `Replay.lean` defines a source configuration (signed head, seven
  controls, four symbols, total signed tape) using the pinned table from
  the audited Minsky cell. That table is solely a specification. The
  physical trace performs one step by selecting a switch/line outlet
  and following a fixed wire; its semantics never consults the table.
- `replay_prefix`: for any array capacity and finite source prefix
  in which every head position fits, a ready actual store traces
  consecutive primitive steps on that array. Every completed cell
  transaction has the exact source tape projection and ready bank
  invariant. An n-move source prefix gives one actual primitive clock
  k with n ≤ k ≤ 1500n. Clock bounds count primitive visits, not CPU
  steps or assumed mechanical timings. The final head is at the
  corresponding actual inlet, before its next primitive operates.
- `replay_to_terminal`: append a specified first terminal transaction
  (source halt, left overflow, or right overflow). These are distinct
  fixed sinks. The current source write commits even on overflow,
  and the terminal state has no outgoing evaluator step. It does not
  equal clamping or a rejection that leaves the source state unchanged.
- `finite_prefix_with_inscription`: every finite source trace has some
  signed interval containing both its positions and its entire declared
  finite input inscription. The store is initialized exactly from that
  inscription and blank at all uninscribed positions. The theorem is
  conditional on the input image actually representing the source
  configuration; it does not implement/verify an external encoder.
  `prefix_in_any_wider_array` proves any wider interval can replay the
  same prefix; initialization agrees on the overlap, and cells added
  outside the inscription start with ready blank banks.
- `Witness.lean`: on [0,1] start in q2 on the left, with symbols 0,y.
  Write y and go right; erase the right y and return; erase the left y
  and exit the left trap. This is a two-move source prefix plus one
  terminal transaction along the fixed primitive graph, not a reference
  dispatcher. The complete route exists with 3 ≤ k ≤ 4500 primitive
  steps. The witness proves the symbol values and commit, not a sharper
  numeral for k.

## What is not proved

No single finite board has unbounded storage. The capacity theorem
chooses the interval from a finite run; it does not make that choice
computable before an unknown program runs, claim a dynamically extensible
board, or provide a general Minsky tag encoder/strong-output decoder.
The result is for ideal abstract fixed routing with one token. It does
not establish collision behavior, gravity/energy supply, reset-free
physical manufacturing feasibility, or mechanical universality.
