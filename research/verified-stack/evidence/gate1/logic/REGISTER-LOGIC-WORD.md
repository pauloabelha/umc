# Shared arithmetic word: actual ADD and SUB on the same 208-site cells

Unlike a separately encoded arithmetic prototype, the two operands use
the exact original RegCell storage pairs at every digit boundary. The
word generator copies the fixed 208-site RegLogic cell at each distinct
physical leaf interval and wires the actual ADD carry ports 8/9 to the
corresponding ADD inputs of the next higher cell. Likewise SUB borrow
ports 11/12 connect to the next higher cell's corresponding SUB inputs.
This is one fixed graph with both operations. No host-level mode
selection occurs between digits.

Successful whole-word outputs are 0/1 (ADD carry), 2/3 (SUB borrow);
fault=4. Every local register read/write return and the per-digit
common logic completion has its own exposed terminal, at 5+9*k+p for
high-to-low physical cell index k. The common logic completion has
**not** been made into a word-wide multi-op chain because that would
lose operation identity. A real marker-based wrapper or separate
completion rails would be needed. No word-wide AND/OR/XOR claim here.

`MarbleCore.RegisterLogicWord.word_meter` composes the literal
`low_meter`/ `high_meter` frame lemmas over the actual fixed wires,
using the finite RegLogic native-checked receipt and its counts.
`word_first` proves a positive exact-length first exit preserving
all A data and the full ready register and caller-marker template,
with B updated in place. The same graph supports both modes at every
positive width. `addition` proves

    value(result) + 2^w*carryOut = value(A)+value(B)+carryIn

and `subtraction` proves

    value(B)+2^w*borrowOut = value(A)+borrowIn+value(result).

`room_cost` proves 2*S+12*L=7*wordCost using the actual S/L meter.
This is the required conditional one-barrel contact budget; actual
native executions may have in-flight return debt, not unmodeled
transport or lift charges. Direct Lean 4.24 warningAsError compile
passed with only standard propext, Classical.choice, Quot.sound;
no sorry/custom axioms. This module depends on RegisterLogic and
RegisterALUWord (its generic receipt-to-meter lemma).

The JS generator matches every supported width 1–24 of the Lean
word graph and data representation: 672 rows / 2,288,096 integers,
all wires, four arithmetic entries, initial template, each operand
unit vector. Reproduce via

```sh
cd prior-art
lake env lean RegisterLogicWordExport.lean > /tmp/reg-logic-word.tsv
cd ..
node research/vtech/lab/test-register-logic-word-export.mjs research/vtech/lab/register-cell.json /tmp/reg-logic-word.tsv
node research/vtech/lab/test-register-logic-word.mjs
```

Widths 1–5 exhaustive across all operands, both modes and both
carry/borrow inputs: 5,456 cases, 3,491,856 actual ideal crossings.
Width8 100 native direct executions: 710,839 executed +52,511 owed
=763,350 required. No stock physics, integrated CPU or completed Gate1
claim. The word graph's typed external wrapping and formal whole-word
native refinement are separate follow-up obligations; local RegLogic
already has the typed and native contract.
