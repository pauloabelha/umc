# Count the entire output distribution, not each exit in isolation

Earlier ColorTraffic bounds one chosen exit using per-site inventory differences
and a redistribution (discordance) budget. This is weaker information than a
bound on the **sum** of the positive differences of several exits: knowing
each exit is ≤ d individually does not establish that their sum is ≤ d.

TerminalBudget.lean removes that loss. A finite list of distinct observed
external outlets E can be arbitrary, including all outlets. Let
A(e), B(e) be the two counts. Define effective d(v) = 0 for neutral sites,
and **also zero** for sorters with equal material destinations; for genuinely
different destinations use the earlier splitDiscord. Then

    sum_{e in E} [A(e)-B(e)]^+
       <= sum_v [held_B(v)-held_A(v)]^+ + sum_v effective_d(v).

The proof is not a separate application of the scalar bound at each exit.
Take a single list of observed destinations (internal sites plus selected
external outlets, with no duplicates), cancel prefixes once, and use the
same outgoing budget across the entire list. Merging positive discrepancies
cannot enlarge their sum. Conservation cancels the internal positive arrival
term exactly as before. A coalesced sorter is provably a single spout:
its two color-specific departure counts combine into the aggregate count.
Its nominal label cannot create a discordance allowance.

With equal settled inventory the held term vanishes. Reversing the
experiments leaves effective discordance unchanged, so the L1 distance
of observed terminal counts is at most twice the effective budget.
No completeness assumption about the observed external list is required.

## Exact witnesses and limitations

Kernel-checked finite example: two sorter sites 0 and 1, four terminals.
Site 0 routes control to 0 and helper to 2; site 1 routes control to 1
and helper to 3. Experiment A has control at site 0 and helper at site 1;
experiment B swaps the colors. Both site supplies are one, both use one
control and one helper, and both end empty. The output vector difference
is (1,-1,-1,1). Each individual positive excess is at most one, but their
sum is two, and effective discordance is exactly two. This witnesses the
strength of a shared budget over separate scalar bounds. It is a finite
routing comparison, not a shared-bit room. Replacing both sorters by
coalesced outlets makes the discrepancy zero, independently replayed.

The incumbent seven-site room emits n at read0 versus n at read1 on
(ST)^n versus (TS)^n and n at through in both. Its positive discrepancy
is n and L1 is 2n; effective budget is 2n. Our inequality is not saturated
by that room and does **not** establish arbitrary-size one-sorter impossibility
or global minimality. Balanced counts remain necessary rather than sufficient
for reachable histories. No physical claim or new paper revision.

## Reproduce

    mkdir -p /tmp/umc-terminal-budget
    (cd ../../universality && lean -DwarningAsError=true -o /tmp/umc-terminal-budget/Balance.olean Balance.lean)
    LEAN_PATH=/tmp/umc-terminal-budget lean -DwarningAsError=true -o /tmp/umc-terminal-budget/ColorTraffic.olean ColorTraffic.lean
    LEAN_PATH=/tmp/umc-terminal-budget lean -DwarningAsError=true TerminalBudget.lean
    python terminal_vector_replay.py

Lean 4.24.0, standard propext/Quot.sound only, except finite witnesses use
propext. No native_decide, sorry/admit, or custom axiom. See receipts.
