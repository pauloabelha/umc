# Search for a cheaper one-barrel room by local rewiring

Freeze before execution. Use the actual seven-site one-helper room specified
in the parent README and replay.py: B, X, C, H, D, L, R, with entries D/B
and three terminal labels 0/1/2. Keep each unremoved site's original type
and initial next-outlet state. Barrel releases precisely both marbles at B.
All individual contacts have arbitrary order; no timing or oracle.

Enumerate (a) every single edge redirection, including an entry or the
barrel's discharge, to any existing site or terminal; (b) deletion of
one phase lever or sorter by replacing every incoming edge by a fixed
choice of destination from its original two outlets; and (c) every such
deletion followed by at most one edge redirection. Retain B and D.
No new component or alternative initial phase bits. Deduplicate exact
netlists. A passing changed design must satisfy every reachable boundary
state from both fresh data bits, every subsequent S and T, and all finite
idle prefixes (including immediate next calls), without any hidden reset.
The resident may retain a different return phase, which is derived by
reachability rather than forced to the incumbent's six checkpoints.

For S require first control exit = old bit, exactly one D contact by
the control, no helper D contacts and no barrier releases; for T require
first exit 2, exactly one D contact by the helper, no control D contacts
and exactly two B releases. On both, state bit complements, resident
never exits. Idle must reach a quiescent resident at B, preserving data
and performing no extra D contacts (all idle prefixes can start the next
call). No reachable nonterminal cycle or deadlock during calls. All
candidate states/edge labels explicit. Preserve the first counterexample
and count exact accepted/rejected. These criteria test a faithful lower
cost variant of the two-meeting mechanism, not every possible stock route,
not mechanical geometry or universal minimality.
