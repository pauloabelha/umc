# Typed/native bridge for the shared multi-operation word

The 208-site RegLogic cell and its parametric fixed-graph arithmetic word
are unchanged. The typed boundary wrapper exposes exactly 4+9w inputs
for width w, rather than all internal leaves:

* Four whole-word inputs: ADD carry0/1; SUB borrow0/1.
* Nine per-digit input operations (AR, AW0, AW1, BR, BW0, BW1, AND, OR,
  XOR) in physical high-to-low order.

There are 5+9w typed exits: ADD carry0/1, SUB borrow0/1, explicit
fault, and nine external digit result labels. Logic operations complete
**at that digit**; their single shared completion never chooses the
next operation inside a word. A future one-call bitwise word operation
needs a real caller marker or separate completion routes. The entire
word graph already uses the same two RegCell banks for all local
operations and full ADD/SUB.

## Kernel-checked connection

* `MarbleCore.RegisterLogicWord.external_meter`, `external_first`: every
  exposed per-digit read/write/logic operation uses the original
  cell's actual graph and preserves the exact entire prefix/suffix
  stores, restoring the selected cell's marker state. No host copy.
* `wordAux_valid`: all actual primitive wire and public terminal
  addresses valid for every width.
* `word_flatten`, `word_count`: exact flattened typed graph with 208w
  actual shared switches. Structural import allocates no extra state.
* `public_enter`, `public_arith`, `public_access`: each named public
  entry maps to the corresponding actual carry/borrow or selected-digit
  RegCell/logic inlet, not a native macro.
* `arithmetic_native`: arbitrary width ADD/SUB, exact whole-state first
  exit and actual mode-specific carry/borrow label; literal primitive
  receipt recovered from the actual entrance meter and refined by the
  Gate 0 native network theorem for every admitted schedule and
  arbitrary matching initial residual helper state.
* `access_native`: the same native refinement for every named
  public per-digit operation on this exact typed word graph; other
  digits' retained logical state is unchanged. All helper return
  stages may proceed only via the existing actual native contacts.
* Both native theorems enumerate every real room exactly once for the
  potential identity: executed contacts + ending helper debt =
  exact required contacts + initial helper debt.

The arithmetic sum/difference interpretation and exact port counts are
the already-proved `addition`, `subtraction`, `word_meter` and
`room_cost`. No new assumptions regarding storage, hidden carry or
borrow, or native schedule have been introduced. The native theorem
does not re-prepare the helpers.

Lean 4.24 direct warningAsError compile succeeded for Access, Typed,
Native against the existing RegisterLogicWord, RippleNative and
Gate 0 adapter proof modules. Standard propext, Classical.choice,
Quot.sound only; zero sorry/custom axioms. The model remains
conditional VTech-Net, not stock VTech geometry or lift/time evidence.

## Exact public interface replay

The Lean executable script `RegisterLogicWordPortExport.lean` emits
each public entry address at widths 1–24. Independently, the JS public
registry in `register-logic-word-ports.mjs` lists the same actual
four arithmetic and per-digit entry addresses on the unchanged word
graph. The comparison verified all 2,796 public port addresses.

320 mixed, repeated calls over the exact same width8 word graph
exercise every operation kind, including arbitrary per-digit writes,
reads and logic, ADD/SUB on the full word, and both carry and borrow
values. All complete states, actual exit rails and every ideal/native
primitive crossing match. No state reload except the initial input:
external operation selection after a first exit preserves every
retained lower bit and return-stage array. Results: 102,616 actual
crossings, 718,312 executed contacts, final debt zero, exact required
718,312 contacts.

Reproduction from repository root (after adding Access, Typed, Native
to the prior-art Lake roots):

```sh
cd prior-art
lake env lean RegisterLogicWordPortExport.lean > /tmp/reg-logic-word-ports.tsv
cd ..
node research/vtech/lab/test-register-logic-word-ports.mjs research/vtech/lab/register-cell.json /tmp/reg-logic-word-ports.tsv
```

Remaining Gate1 work: whole-word logic with explicit preservation of
operation identity, shifts/comparison, efficient register routing/RAM,
and CPU integration. This artifact does not close the complete gate.
