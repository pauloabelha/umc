# Where does the operation survive the merge?

This exact finite example uses the canonical six-switch fixed board on page
54 of the Fixed-Wiring edition (main e6d4bdaa, source table introduced at
27890d6). It is not a new circuit, stock-parts proof, or new universality
theorem. It identifies where a bit of continuation information actually
lives. The two data pairs are AU/AV and BU/BV; the two temporary switches
are RU/RV. The table and native engines are pinned by Git blob ID.

Compare two requests:

| Event | INC on 3 (overflow) | DECJZ on 0 (zero) |
|---|---|---|
| Visits already completed | 4 | 10 |
| AU AV BU BV poses | 0000 | 0000 |
| Next address | RU.Blind (9) | RU.Blind (9) |
| RU RV poses | 00 | 11 |
| Remaining input/outlet chain | 9 → 10 → 11 → 8 → Overflow | 9 → 10 → Zero |
| Final poses | 000000 | 000000 |

The two histories physically reuse the same data sites, and at the matching
inlet they have the same data poses. The different required futures are not
encoded in the input port or past history alone; the retained R pair carries
the distinction at this particular checkpoint. It is consumed and both
runs leave the pair clear.

Lean (4.24.0) checks the complete prefixes and tails, and
`erased_view_cannot_predict` proves there is no deterministic function
of data poses and inlet alone giving the eventual outlet for both.
The proof uses two reachable, terminating witnesses, not a hypothesis
that makes the conflicting states unreachable. Across all eight
canonical requests, the 36 running snapshots reduce to 30 data+inlet
views; six groups conceal different required future outlets.
`all_requests_exit` checks the 16-visit bound contains every first exit;
`all_snapshots_have_outcome` checks each reachable snapshot terminates.
`ru_sufficient_check` and `rv_sufficient_check`, with
`single_marker_suffices`, show either individual R coordinate suffices
to distinguish the eventual outlet on this finite set. This observational
result does NOT establish that a physical switch can be removed, that
the abbreviated state determines a full future trace, or that arbitrary
noncanonical states work.

The native replay checks every crossing against independent local
shared-switch transitions, across 102 scheduling policies for each of
eight requests. No state is reset mid-request and no observer routes the
marble. This serves as the discrete L1 connection, not a complete physical
trajectory or L0 certificate. The projection is defined only on retained
ideal bits and port; resident helper microstates may differ.

Reproduce from this directory:
```sh
lean -DwarningAsError=true MergeMarker.lean
node verify.mjs
sha256sum -c SHA256SUMS
```
