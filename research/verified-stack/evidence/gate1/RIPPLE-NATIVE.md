# Parametric actual native refinement of ripple addition

This final bridge imports the already-checked `RippleTyped` and the Gate 0
`OneBarrelReceiptAdapter`; it does not add another macro transition.

* `PriorArt.RippleNative.event_port` proves that the actual event inlet is
  the current S/L port of the shared circuit.
* `PriorArt.RippleNative.meter_events` extracts the same event list from
  the actual fixed-wire execution whose entrance counts were proved in
  `RippleMeter.word_meter`. Each event is replayed against the real
  primitive rows and static destination. Its length and native completed
  cost are proved from the observed event list.
* `PriorArt.RippleNative.native_word` composes that exact replay with
  Gate 0's native `replay_metered`. For every width n+1, any bit-encoded
  operands and carry-in, every matching initial native state (including
  unfinished helper stages) and every native `Delay` stream, there
  exists a genuine native `Metered` run of exactly the proved number of
  calls, reaching the correctly updated full retained state and actual
  outgoing carry. No helper is reinitialized. Summing contacts over
  exactly the real room enumeration gives:
  
      executed_contacts + ending_helper_debt
        = 7*wordCost + initial_helper_debt.
  
  `wordCost` is the exact arithmetic-dependent sum proved in
  `RippleWord.word_first`; `word_meter` counts the actual primitive
  visits, not a native arithmetic oracle. This statement accounts
  for pending inactive-room returns as well as active-room contacts.
* `PriorArt.RippleNative.initial_matches` establishes the matching
  initialization from the exact encoded operand image. This separate
  theorem prepares the initial state only, and is not invoked in
  `native_word`, which works from arbitrary matching residuals.

Fresh local Lean 4.24.0 compile with warningAsError using the existing
Gate 0 adapter and exact RippleTyped/Meter/Series proof modules. Axiom
audit: propext, Classical.choice and Quot.sound for native_word,
meter_events and initial_matches; propext and Quot.sound for event_port.
No sorry/admit or custom axiom in these results.

The formal native model is the conditional seven-site one-barrel
construction; the result is **not** evidence for actual commercial toy
barrel/handoff laws, fitted paths, lifts, physical timings or energy.
The independent Reg(1) storage primitive has a different public contract,
so the shared Reg/ALU/CPU integration remains open.
