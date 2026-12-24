# Can two sites serve as one?

Freeze before running. Start from the seven-site one-helper room, preserving
B (two-marble barrel), D (the data lever), and every type. Test pairwise
coalescence of distinct sorters X/L/R or the phase levers C/H. Keep the first
of each pair in lexical order as representative; redirect all incoming edges
of the removed site to it. Its two outlets may each point independently to
any surviving site or terminal 0/1/2. Enumerate these joint outlet assignments
and at most one additional redirect of any other source outlet, including
entry wires and barrel discharge. No additional parts, type changes, phase
initialization changes, or dynamic routing. Removed phase bits are inert.
Deduplicate exact netlists. Do not admit a different initial state.

Use the unchanged mutation-audit contract and checker: both fresh bits,
arbitrary schedule at every reachable boundary and idle prefix, exactly
one correct D interaction, complement, correct exits, T exactly two tips,
S zero, no helper loss, no cycles/deadlock; idle must home to B without
changing data. Derive actual reachable boundary set; preserve all rejected
counterexample traces and verify accepted graphs independently. This searches
only the stated pairwise-coalescence neighborhood, not all six-site machines,
and only ideal event semantics, not physics.
