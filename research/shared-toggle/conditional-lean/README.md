# A checked conditional write at one shared inlet

Imagine two callers, each able to request either of two memory bits. Set
the requested bit to one and report what it was to the original caller.
The marble must take the *same* continuation inlet for old zero and old
one. At that inlet the route by itself reveals neither the old bit nor
the caller. Where are they?

The literal design answers with retained state. The caller/address tag
is one-hot, and the two value replicas carry the old bit. None of the
payload bits has changed. The continuation reads the value, follows the
one-hot tag, and clears both kinds of temporary state. On an old-one
call it does not traverse any payload leaf after merging; on old zero
it traverses the requested address only. It returns to the correct
caller on the old-value exit, restores every auxiliary leaf, and sets
only the selected logical bit.

**Lean declarations.** `mergeInvariant` checks the common inlet and all
188 leaf bits for each of four request ports and four initial words.
`continuation` checks the same cases from that inlet, including which
memory addresses were traversed. `publicContract` composes the two:
only the observation tally resets at the merge. `internalBeforeCheckpoint`
states why a successful later checkpoint rules out an earlier public
exit: there is no transit out of a public exit.

**Correspondence.** `export_wiring.py` translates every ideal-model
site index and every literal output in the archived ideal probe to a
Lean table. Each inbound site has a line and switch, the switch selects
the old bit, every traversal flips the one leaf, and the selected fixed
wire is then followed. Physical location, continuous time, collisions,
and the mechanical implementation of these ideal primitives are not
modeled here. `export_certificates.py` suggests intermediate snapshots
from the same probe. They are not assumptions: Lean reduces each small
route segment using only its wire table and transit semantics, then
composes the checked segments. The end conditions are stated in terms
of separately defined masks and logical request/word operations, not
read back from the generator. No native checker or external oracle
enters the proof.

## Reproduce

Run from this directory with Lean 4.24.0:

```sh
set -o pipefail
PYTHONDONTWRITEBYTECODE=1 python3 export_wiring.py | cmp - Wiring.lean
PYTHONDONTWRITEBYTECODE=1 python3 export_certificates.py | cmp - Certificates.lean
lake build
```

The proof checks a fixed two-address SET-to-one circuit, not a uniform
expanding tape or a controller capable of running a supplied program.
It does not bridge the separate source-to-Minsky initialization and
halting obligations. The ideal cut is archived with the executable
probe; no new physical claim is made.
