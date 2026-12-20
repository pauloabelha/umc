# One tagged bank, four observable exits

At the top of the two-entry counter bank, incrementing a full word
and borrowing from zero eventually leave the same zero word and take
the same INC edge. No stateless connector can distinguish those cases.
The circuit remembers one fact elsewhere: **did this marble enter by
DEC?** Six leaves implement that one retained bit and its independent
entry paths. This is the existing literal [compiled bank][compiled],
not an addressed multi-caller dispatcher.

The tag begins clear. DEC crosses blind entrance A, which sets the tag
while retaining the ordinary bank entry as its fixed continuation.
If DEC sees a positive word, the bank's ordinary DEC exit crosses
blind entrance B to clear the tag. At zero the borrow visits every
limb, turning it to one; the top DEC output is wired back to the low
INC entrance. The same retained word then rolls back to zero. Its
INC edge merges with ordinary INC overflow *before* reading the tag.

| Entry and word | Literal route after entry | Public exit | Bank word at exit |
| --- | --- | --- | --- |
| INC, not full | INC ordinary | incremented | successor |
| DEC, positive | A → DEC ordinary → B | decremented | predecessor |
| DEC, zero | A → DEC edge → INC edge → Read old one | zero | original zero |
| INC, full | INC edge → Read old zero → C | overflow | wrapped zero |

Each public exit has the tag clear and all four auxiliary leaves
restored. The C passage matters: Read toggled a clear tag to one in the
overflow row, so a direct connection to overflow would leave the
machine dirty.

## Checked boundary

`CounterTagged.lean` imports the paired bank and six-leaf tag from
their pinned Lean projects. `tick` changes one primitive leaf at a
time; `connectBank` and `connectTag` only translate named ports into
their fixed continuations. The two segment lemmas show that an
independently checked passage embeds into that composite graph.
The four separate public theorems compose them for **every nonempty
width**:

- `increment`: exactly the bank transits, (v+1), clear tag.
- `decrement`: A's 10 transits, the bank transits, B's 6; (v-1),
  clear tag.
- `zero`: A's 10, (2n) borrow, (2n) restoration, and 2 Read
  transits; the original word is restored, clear tag.
- `overflow`: bank transits, 2 Read transits, C's 10; distinct
  overflow port, wrapped zero, clear tag.

The bank timing is quantified by the exact scan of the input and is
at most (2n) per pass. `noEarlyOutput` rules out an earlier public
exit along any successful later run. The precondition is a paired
bank and clear caller tag; the terminal results prove that they are
ready for another call. A controller providing that call is not
implemented here.

`TaggedTrace.lean` is an observer only. Its generated test reads the
archive's literal JavaScript wiring and checks **each** visited leaf,
inlet mode and old bit, plus public exit and the exact six tag bits and
each bank leaf bit, for all 28 start/command combinations at widths 1–3.
The arithmetic proof at arbitrary width is separate from these
cross-checks. The older JavaScript receipt independently includes
interleaved calls and a cut top-borrow wire; those tests are not claimed
as new Lean cut proofs.

## Reproduce

With Lean 4.24.0 and Node on PATH, from this directory:

```sh
set -o pipefail
node export_trace_check.mjs | cmp - TraceCheck.lean
node ../counter/compiled-counter.mjs | cmp - ../counter/compiled-results.json
lake build
```

Only standard Lean axioms appear in the audit; no native checker or
placeholder. These are ideal primitive transitions, not collision or
hardware claims. The next obligation is literal program/continuation
dispatch for two tagged banks and then output-preserving refinement to
an actual universal Minsky reference. The four exits do not supply it
for free.

[compiled]: ../counter/compiled-counter.mjs
