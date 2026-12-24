# Whole-word Reg-backed ADD and per-bit R/W

This is the width extension of the 108-leaf externally read/writeable
bit cell (REG-ALU.md). It is not the smaller standalone 34-site
ripple proof, nor a bit-copy bridge. The same RegCell A/B components
serve each arithmetic and externally addressed operation. Other
logic operations or RAM caller interfaces are not assumed.

## Construction and ports

Each word of width w>0 allocates 108w ideal S/L leaves, with two
Reg(w) stores embedded physically as the corresponding 16-site A/B
blocks within each 108-site digit. The high-order digit occupies the
lowest physical block index; the low-order digit occupies the last.
The carry0/carry1 outputs from each digit are wired directly into
ADD0/ADD1 of the next higher digit, and carry from the highest goes
to the final output 0/1. Fault exit 2 is separate. There is no host
restart or intermediate computation during an ADD.

Public entrances:
- 0,1: one whole-word traversal starting with carry0 or carry1.
- 2+6*k+op: direct R/W operation of physical digit k (0=high),
  op=AR,AW0,AW1,BR,BW0,BW1 in order.

The corresponding external R/W return is 3+8*k+localOutput, distinct
for each caller. The generated typed blueprint has 2+6w public
entrances and 3+8w external exit identifiers (carry0/carry1/fault
and each digit's eight R/W exits). Port arithmetic is static
construction; each visited leaf uses only its own state and fixed
wire.

## Formal results

- `RegisterALUWord.word_meter`, `word_first`: arbitrary width,
  complete literal first-positive ADD traversal with exact S/L counts,
  full retained result, carry. S/L count per digit equals
  RegisterALU.perKind with actual carry-in; wordHalf sums these.
- `arithmetic`: integer B result + 2^w carry = input A+B+cin,
  while A remains unchanged. `half_cost`: exactly 2*wordHalf ideal
  visits. `cost_bounds`: 48w ≤ visits ≤ 142w. Charge is 14*wordHalf.
- `RegisterALUWordAccess.external_meter`, `external_first`:
  arbitrary selected bit external R/W operations on that same word
  graph, with all other digit stores/marker latches preserved and exact
  local counts.
- `RegisterALUWordTyped.wordAux_valid`, `word_flatten`, `word_count`,
  `public_add`, `public_access`: actual typed blueprint, exact
  all-wire flatten, 108w unique leaf sites and correct public entries.
- `RegisterALUWordNative.word_receipt`, `word_native`,
  `external_native`: literal event receipt, independently checked
  first exit, full native room run with arbitrary matching initial
  helper stages and any admissible schedule, exact charge-debt law
  for whole-word ADD and per-bit R/W.
- `RegisterALUWordBridge.load_physical`, `access_then_add`: the
  physical high-to-low retained-state view equals the arithmetic
  low-to-high operand representation. A successful arbitrary selected
  R/W call followed by a whole-word ADD uses the **actual exact**
  state returned from the first call. Only its cursor is externally
  relaunched. No host copy or helper-state reset is needed.

All theorems compile with warningAsError on Lean 4.24.0. The proof
imports only the generic low/high frame and meter lemmas from RippleSeries
and RippleMeter; their separate 34-leaf arithmetic is not used to prove
the new word circuit. No custom axiom or sorry.

## Reproduce

From prior-art (after the RegALU one-bit package is integrated, with
the pinned native VTech lab):

```sh
lake env lean -DwarningAsError=true --run ExportRegisterALUWord.lean > /tmp/word-lean.json
node test-regalu-word.mjs ../research/vtech/lab register-cell.json regalu.json /tmp/word-lean.json
lake build
```

The test independently constructs each whole word from the same
single-digit literal data then compares every wire and public entry
against the Lean-exported entire graph at widths 1,2,4,8,32.
It executes genuine local native room transitions for all A,B,carry
at widths1/2/4 under 10 schedules and persistent mixed per-bit R/W
and single-traversal full ADDs at widths8/32 under 10 schedules,
with no retained-state reset. Deliberately severing the inter-digit
carry rail fails.

8,080 accepted operations including 6,160 complete ADDs; 3,277,838
literal S/L visits. Native modeled contact balance:
22,748,307 actual + 1,770,957 final debt =
22,944,866 charge + 1,574,398 start debt = 24,519,264.
Debt figures are sums over operation boundaries, with explicit
nonzero initial debt in some sequences.

This remains a conditional abstract VTech-Net event model, no
continuous collision or stock-fit proof. The typed import gives a
balanced ownership tree; it does not claim a physical 3D router.
A reusable arbitrary-address CPU dispatch/controller and RAM+ALU
composition are still open, so Gate1 is not closed.
