# Dynamic two-word, two-bit serial RAM (bounded verified experiment)

The whole-word return is an exterior register: a read is not a host peek
or a word-sized one-of-four exit. LOAD and STORE transfer two actual bits
through two distinct cut writes, in order, while keeping the read source
and all unrelated retained state unchanged. They each have one ordinary
completion exit; SETADDR0 and SETADDR1 have their own completion exits.

## Actual gate design

There are twelve 16-site RegisterCell instances (192 shared-switch sites,
576 fixed wires). Instances 0–5 are synchronized copies of the retained
address bit. Instance 0 serves LOAD bit0, 1 serves LOAD bit1; instances
2–5 serve STORE(bit index, observed source bit). Instances 6–9 are the
two actual 2-bit words (cell 6+2*address+bit), instances 10–11 the actual
external 2-bit register. All use the existing RegisterCell three-operation
contract READ/W0/W1 and the same physical data replicas + ready flags.

LOAD reads its retained address; follows the selected memory cell;
the *actual* R0/R1 exit routes to external D0.W0/W1; both completion
exits route to the next bit's address reader. The second bit's write
completes LOAD. STORE first reads exterior D0; R0/R1 chooses the address
reader belonging to that bit value, then its actual address read selects
the addressed RAM W0/W1. Both write exits route to D1.READ, then STORE
completes after the final selected memory write. SETADDR0/1 traverses
the actual W0/W1 entrances to all six address copies and restores their
flags. There is no state-dependent compiler wire or synthetic bit load.

## Proof and validation

* SerialRAM12.lean: exact fixed 192-site graph, typed wire bounds,
  literal trace checker, expected retained state/cut/cost specification.
* SerialRAM12Native.lean: exact typed blueprint, native meter for any
  accepted literal trace, negative controls. Merging the exterior bit0
  W1 path into W0 changes the retained output and actual cut, and
  deleting the distinguishing cut event is rejected.
* SerialRAMRouting.lean: concrete local-event/replay redirection; the
  whole layout is the statically rewired 12-cell RegisterBank. Reusing
  proved local calls preserves all unrelated physical state.
* SerialRAMMacro.lean: the actual local cell trace, lifted and retargeted,
  has exactly the declared cut and contact charge. A tiny proof-side
  MacroState schedule checks each continuation using the actual exit;
  the generic theorem accumulate_refines expands it to literal ordered
  events on the whole layout. It is not an alternate execution engine.
* SerialRAMProof.lean: all 512 bounded logical states/operations checked
  by kernel reduction of the tiny macro schedule (128 LOAD, 128 STORE,
  256 SETADDR); composition turns every certificate into an actual
  primitive first exit. No prior terminal can be traversed. Full
  initial/final states contain every physical helper/replica, not merely
  an output value or a selected logical word.
* SerialRAMMetered.lean: uniform command contract including actual
  typed-hierarchy replay, full native state and every admissible
  lower-level delay/priority stream. The helper stages are carried
  through every call; there is no implicit return reset.

LOAD/STORE cost 64+10*Hamming(source,destination) switch calls (64,74,84).
The ordered cut transcript contains exactly two writes with selected
target and actual carried bit value. Address SET costs 48 or 108 calls.
The exact modeled contact potential is 7*switchCalls + start debt =
executed contacts + end debt; it excludes passive rail/lift travel and
physical timing. Source, sibling word, retained address and ready flags
are preserved except where the explicit operation specifies a write.

The first attempted all-state proof kernel-reduced the entire 192-site
machine separately for all 512 cases and was OOM-killed (137).
No result from that failed run is relied on. The structural
RegisterBank-frame/redirection and tiny macro schedule proof avoids
that problem and does not use native_decide. All six final Lean modules
compile with warningAsError and standard axioms only. JS replay
serial-ram12-replay.mjs evaluates the actual S/L transitions on all
512 cases, including complete retained arrays and both cut writes.

## Reproduction and limits

From this directory use the same Gate0 Lean 4.24 project imports;
compile the six modules in the order listed above (Native before Routing,
Macro before Proof and Metered). Run:
  node serial-ram12-replay.mjs /path/to/research/vtech/lab/sl-network.mjs

This is a bounded 1-address-bit, 2-word, 2-bit implementation. A
possible generalization is 3w static binary decoder trees (LOAD for
each bit, STORE for each bit and observed source value), replicated
address readers at each node, and one addressed register cell per word
and bit. One needs a proved address-copy update and decoder induction.
If those contracts hold, routing k decisions per bit costs O(kw)
logical switch calls, not O(k+w). This remains an architecture proposal,
not a general theorem. Geometry, physical rails, energy and stock VTech
qualification remain outside these discrete model claims. Gate1 remains
open.
