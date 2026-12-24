# Parametric ripple addition over the actual flattened S/L circuit

This extends the finite one-bit artifact without changing its claimed
mechanism. The recursive word generator joins one low digit after the
existing high-digit graph, shifts its internal leaf IDs, and maps its
carry rails to the existing high-digit graph's two entrances. Every
storage slot remains owned by the original leaf; neither the carry nor
data update is calculated by the wire executor.

## Checked theorems

* `PriorArt.RippleSeries.low_step`, `high_step`, `low_run`, `high_run`:
  one actual `Certificate.advance` and its finite runs on the literal
  concatenated graph preserve the other bank's store. No macro transition.
* `PriorArt.RippleWord.blueprint_count`: 34n switch sites.
* `PriorArt.RippleWord.load_count`: every physical switch has its retained
  state represented.
* `PriorArt.RippleWord.word_run`, `word_first`: arbitrary positive width
  reaches exactly the first external carry exit, at exact sum of actual
  local call counts. A's data, B's updated sum and all marker/duplicate
  states are represented by the entire expected ready template. The proof
  uses the actual 34-site `full_adder` and the framed local executions,
  then `Common.run_append` to concatenate their concrete primitive runs.
* `PriorArt.RippleWord.arithmetic`: value(sum) + 2^n × carry = value(A) +
  value(B) + carry-in. This interpretation is separate from execution.
* `PriorArt.RippleWord.wordCost_bounds`: 36n ≤ wordCost ≤ 50n.
* `PriorArt.RippleMeter.word_meter`: counts the actual S and L inlet
  labels along the flattened graph; they both equal wordHalf.
* `PriorArt.RippleMeter.half_cost`, `room_cost`: actual S/L count implies
  required completed-room cost 2·S+12·L = 7·wordCost. This is the
  mathematical completed-work cost, **not** a claim that all physical
  contacts are complete at the first control exit. Native schedules can
  leave helper debt; Gate 0's native refinement provides the contact/debt
  correction when instantiated.
* `PriorArt.RippleTyped.valid_word`, `typed_block_exact`,
  `typed_entry_exact`, `typed_block_first`: the actual word graph
  passes typed wire validation and is imported through the Gate 0 verified
  balanced hierarchy; the wrapper exposes only its two intended carry
  inlets. Flattening preserves the exact graph, public entries and
  first-exit arithmetic contract at every width. The third output port
  is the explicit failure rail, not a successful arithmetic result.

These are full parametric claims about the ideal flattened graph,
not about the six-site Reg(1) storage interface, a shared CPU, or stock
VTech parts. The latter remain Gate 1 work. There is no arbitrary
physical-geometry or timing claim.

## Independent executable correspondence

`RippleWordExport.lean` emits the actual Lean word graph, entry mapping,
initial switch image, and all single-set-bit images for each operand over
every JS-supported width 1–24. `test-ripple-word-export.mjs` compares all
wire integers and all state entries against the actual JS generator:
672 rows, 374,048 integers, zero discrepancies. The test covers every
supported width, each of the three wire outputs at each switch, both
public inputs, all-zero data/template, and every operand storage pair.
The Lean induction itself is not bounded by 24.

Run from repository root (after adding the new Lean modules to the
prior-art Lake roots and building):

```sh
cd prior-art
lake env lean RippleWordExport.lean > /tmp/ripple-word.tsv
cd ..
node research/vtech/lab/test-ripple-word-export.mjs /tmp/ripple-word.tsv
```

Fresh direct Lean 4.24.0, warningAsError, compiled the Series/Meter/Typed
proofs against the same previously audited local Certificate/Common and
Gate 0 FlatImport dependencies. Axiom audit: propext and Quot.sound for
word_first, arithmetic, word_meter, room_cost and valid_word; standard
Classical.choice additionally appears in wordCost_bounds and the typed
import theorems. No custom axioms or sorry/admit. New source module roots:
RippleSeries, RippleMeter, RippleTyped. The executable export is a script,
not required as a proof library root.
