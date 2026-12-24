# Complete word ALU arithmetic and bitwise operations, chosen direct design

**Gate 1 milestone**, not a complete CPU. This version closes the
operation-identity gap of the previous 208-site common-logic-completion
cell. The first 32 switches remain the two *actual* original RegCell
stores (three synchronized data pairs each), not copies made by software.
The generator gives AND/OR/XOR separate actual completion rails by
splitting two formerly identical writer caller continuations. There are
216 switches per digit, including 184 actual marker and return switches.

A complete word of width w is one fixed graph of 216w primitive S/L
sites. Its seven whole-word entry rails denote ADD carry0/1, SUB
borrow0/1, AND, OR, XOR. Each actual digit's completion rail selects
the correct *same operation* input of the next significant digit.
ADD/SUB retain actual carry/borrow in the rail; logic retains the
operation identity in the rail. No host code chooses subsequent
operations or bits. B is updated in place; A, all unrelated bits and
all auxiliary ready template states are preserved.

The typed external interface has 7+6w inputs (seven whole-word modes
and six ordinary Reg read/write operations per physical digit) and
8+8w exits (ADD carry0/1, SUB borrow0/1, AND/OR/XOR distinct outputs,
explicit fault, and individual R/W outputs). Per-digit logic is now
an internal route of the complete word, not an independently exposed
single-digit operation. Ordinary per-digit R/W remains fully exposed
on the same retained store.

## Comparison with honest alternative

The previous 208-site cell merges all logic results. A 220-site
candidate adds an actual three-caller marker bank (12 sites), sets a
one-hot caller before entering the shared logic mechanism, then scans
and restores that marker after the common completion. We implemented
that alternative and checked all 52 local initial cases, full ready
state and distinct output, but did not formalize it as a new Lean
module. The direct 216-site re-synthesis simply splits two writer
continuations, and has four fewer sites. This is a comparison of two
actual constructions, not a universal minimum proof.

Per-kind count k, equal actual S and L calls (total primitive
crossings 2k, required native modeled contact budget 14k):

| Operation | 208 base k | 220 wrapper k | chosen 216 k |
|---|---|---|---|
| ordinary AR/BR | 18 | same | same |
| ordinary AW | 4 unchanged / 9 changed | same | same |
| ordinary BW | 8 unchanged / 13 changed | same | same |
| ADD0 | 24/69 (A=0/1) | same | same |
| ADD1 | 75/30 (A=0/1) | same | same |
| AND | 48/53 (A=0,B=0/1), 36 (A=1) | base+4 | same as base |
| OR | 42 (A=0), 59/54 (A=1,B=0/1) | base+8 | same as base |
| XOR | 48/95 (A=0/1) | base+12 | 48/103 |
| SUB0 | 54/115 (A=0/1) | same | 54/119 |
| SUB1 | 121/60 (A=0/1) | same | 125/60 |

Thus the direct candidate saves area and AND/OR/XOR contacts
relative to the wrapper, but incurs four extra S plus four extra L
on the SUB toggle path. There is no claimed global optimality.

## Kernel proof, actual native refinement

All following new Lean modules compiled directly with Lean 4.24
warningAsError; only standard propext, Classical.choice, Quot.sound
are reported where needed. Zero sorry/admit/custom axioms.

* `RegisterLogicDistinct` proves `preserves_register_wires`, exact
  typed local graph, every original external R/W and arithmetic/logic
  first exit across all 52 legal cases, entire retained state and
  actual counts, repeated calls and `native_honesty`.
* `RegisterLogicFullWord.word_first`, `word_meter`: parametric
  first positive exit on the actual flattened circuit by framing
  low/high physical subgraphs and concatenating the literal local
  events. Exact total S and L counts from actual entrance traversal.
* `addition`, `subtraction`: numeric contracts for in-place sum
  and difference, A preserved. `logic_pointwise`: every output
  bit equals the specified input Boolean operation, independent of
  incoming carry/borrow for logic modes.
* `word_count`, `word_flatten`, `public_arith`, `public_access`:
  all widths valid typed wires and exact physical leaf/public port
  identities; no hidden internal ports.
* `external_first`, `access_native`: selected per-digit original
  register operations preserve the complete other-cell frame on
  the same word graph.
* `word_native`: for every positive width, every whole-word operation,
  every matching initial residual native state and every admitted
  asynchronous schedule, obtains the actual primitive event list
  and genuine native metered history reaching the correct full
  state and mode-specific terminal.

Exact native contact identity over every real room:

    executed contacts + final helper debt
      = 7 * actual ideal switch-call count + initial helper debt.

This theorem is conditional on the seven-site one-barrel local laws;
it says nothing about stock-part physical qualification, fitted geometry,
actual lifts/time or energy consumption.

## Reproducible executable evidence

The generated local Lean file contains wire data only; expected
behavior and cost are independently stated in the proof. Tests require
the exact generated source. The word export compares every fixed wire,
public entry, baseline state and every input unit-vector state across
**every JS-supported width 1–24**: 672 rows, 2,377,968 integers, no
disagreement.

* Local: 52 ideal cases, 4,128 actual crossings; 156 native cases,
  12,384 native calls, 82,864 executed +3,824 owed =86,688 required.
  256 mixed same-store local operations, 19,364 calls, 135,539 executed
  +9 owed =135,548 required.
* Whole word: 9,548 exhaustive cases widths1–5 including both flags for
  ADD/SUB, 5,683,824 actual ideal crossings. Width8 350 mixed calls
  (all arithmetic/logic and external R/W on the same retained word
  state), 240,968 actual primitive crossings; independently stepped
  lower room history executed 1,686,776 contacts +0 owed =
  1,686,776 required.
* Mutants: corrupted borrow exit, malformed terminal domains/restore
  and deliberate XOR completion merged into next AND inlet are rejected
  or fail specified state/exit comparison. No oracle supplies operation
  identity after that branch.

Reproduce from repository root:

```sh
node research/vtech/lab/emit-register-logic-distinct.mjs research/vtech/lab/register-cell.json \
 | cmp - prior-art/RegisterLogicDistinctData.lean
node research/vtech/lab/test-register-logic-distinct.mjs
node research/vtech/lab/test-register-logic-full-word.mjs
node research/vtech/lab/compare-logic-completions.mjs
cd prior-art
lake env lean RegisterLogicFullWordExport.lean > /tmp/full-word-native.tsv
cd ..
node research/vtech/lab/test-register-logic-full-word-export.mjs research/vtech/lab/register-cell.json /tmp/full-word-native.tsv
```

Lean roots, in dependency order: RegisterLogicDistinctData,
RegisterLogicDistinct, RegisterLogicFullWord, RegisterLogicFullWordAccess,
RegisterLogicFullWordTyped, RegisterLogicFullWordNative. Export is a
script. Existing dependencies RippleSeries/Meter/Native, RegisterALUWord
(generic receipt-to-meter theorem), RegisterBlueprint, Gate 0 adapter.

Still not complete Gate 1: shifts, comparison/flags (not merely carry/
borrow), integrated efficient RAM, Marbly CPU instruction routing and
whole CPU acceptance. Preserve the 208/220/216 designs and the older
specialized 34-site arithmetic proof as honest alternative architectures.
