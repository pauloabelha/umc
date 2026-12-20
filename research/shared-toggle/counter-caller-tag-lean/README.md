# A caller tag with two return lanes

Several instructions may send their marble through the same bank
inlet. After the operation the marble knows its result from the
outgoing lane, but that lane by itself cannot tell it which instruction
to continue. Put a one-hot tag beside each caller, and pass through
the caller's arm inlet before merging into the bank.

The literal tag is the existing `bus(...,2,3)` from
[conditional-writeback](../conditional-writeback/README.md): two
nondestructive readers, three blind flips, 32 leaves, 96 local output
wires. The old mark is stored in four leaves, two for each reader.
The other 28 auxiliary leaves return to their initial values at every
public exit. Name the readers and clears by the bank's possible
return lanes:

| Tag inlet | Local transits | Meaning |
| --- | ---: | --- |
| Arm | 28 | Toggle the mark before merging. Call only from clear. |
| Read zero lane | 44 | Report clear/marked on that lane's two outputs; preserve all leaves. |
| Read positive lane | 44 | Same behavior through independent ports. |
| Clear zero lane | 28 | Toggle after a zero-lane hit, then use its fixed continuation. |
| Clear positive lane | 28 | Toggle after a positive-lane hit, then use its fixed continuation. |

A blind flip is **not** an unconditional clear. If mistakenly used on
an unarmed tag, it arms it instead. By contrast, reading an unarmed
tag, on either lane, preserves the complete clear tag and takes only
its miss exit.

```text
 fixed return lane
       |
  Tag 0 reader -- miss --> Tag 1 reader -- miss --> ... --> NO MARK
       |                          |
      hit                        hit
       |                          |
  Tag 0 clear                Tag 1 clear
       |                          |
  caller 0's exit            caller 1's exit
       (same return lane throughout)
```

`CallerTag.transition` checks every entry at both initial marks in
Lean. `export_tag.py` uses the archived bus generator and checks all
four embedded tags in the 188-leaf SET graph: every position and
initial leaf, all 356 internal connections, all 28 named handoffs,
and its arm inlet. Some published handoffs connect straight back into
the same tag's *other* inlet, which is still an explicit connector.
`TraceCheck.lean` then checks all ten full literal leaf sequences and
terminal configurations against that generator.

`CallerScan.firstMark` proves arbitrary-length first selection for
the explicit scan wiring above. After (i) misses the marble takes
the correct lane's local clear and that tag's fixed output at transit
(44i+72). The skipped tags are unchanged, the selected tag is clear,
and all later tags are untouched. Its numeric index is a description
of which exit was reached, not an input to routing. `allClear`
proves the separate no-mark exit after exactly (44n) transits;
`noEarlierReturn` rules out any earlier, wrong caller in a run that
reaches the certified exit.

The tag is 32 leaves per caller, and the fixed wires and route cost
matter. This proves the ideal caller-return scan; it does not yet
compose arbitrary compiled instructions with the two banks, solve
physical layout/transport, or assert overall Minsky universality.

## Reproduce

From this directory with Lean 4.24.0 on PATH:

```sh
set -o pipefail
PYTHONDONTWRITEBYTECODE=1 python3 export_tag.py wiring | cmp - TagWiring.lean
PYTHONDONTWRITEBYTECODE=1 python3 export_tag.py trace  | cmp - TraceCheck.lean
lake build
```

The local tag transition is axiom-free. The scan uses only the
standard axioms listed in the receipt; no native checker or placeholder.
