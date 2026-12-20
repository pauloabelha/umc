# First fixed two-instruction write-right program

The Q instruction writes zero and advances. Its productions emit names
that are already live in the same immutable tag table: parity zero
enters X (write one), parity one enters Y (write zero). Each next
instruction uses the previously proved 16-rule family with a disjoint
prefix and its selected output headers wired by literal names. The
observer never adds or changes a production. Its only role is to
recognize and compare a structural ready image and stop observation
when the second instruction has completed.

| Program | Input right count | Writes | Final left count | Tag steps | 7×4 moves |
|---|---:|---|---:|---:|---:|
| Original | 0 | 0, 1 | 1 | 14 | 11,333,042 |
| Same original | 1 | 0, 0 | 0 | 13 | 20,090,111 |
| Q destinations swapped before encoding | 0 | 0, 0 | 0 | 12 | 20,559,351 |
| Same swapped | 1 | 0, 1 | 1 | 15 | Not run on table |

All 39 positive structural checkpoints on the three table paths agree
with the independent source recurrence. The counterfactual changes
the program before encoding, not the rule table while running. The
distinct E namespaces record re-entry and have padding rules, so
this is not a halt demonstration. This experiment is not a universal
compiler, a proof about arbitrary inputs to the 7×4 table, or a
mechanically executed marble circuit.

Reproduction from this directory (Python standard library):
```sh
set -o pipefail
here=$PWD
root=/path/to/umc
sha256sum -c frozen.sha256
(cd "$root" && sha256sum -c "$here/upstream.sha256")
PYTHONDONTWRITEBYTECODE=1 python3 probe.py "$root" | cmp - receipt.jsonl
```

At source level, for general counters n and m=2k+p, Q restores the
same counter representation with left count 2n, right count k and
header selected by p. The selected instruction writes w=1-p (or w=p
in the swapped program). Thus the second re-entry has left count
4n+w, right count floor(k/2), and its destination is selected by the
parity of k. This arithmetic composes the existing local contracts
under disjoint renaming; this directory provides a finite executable
test, not a new Lean composition lemma.
