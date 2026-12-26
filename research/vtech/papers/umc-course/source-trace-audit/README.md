# Source trace witnesses for the student course

Run from this directory:

```sh
sha256sum -c source.sha256
node test.mjs
sha256sum -c SHA256SUMS
```

This additive audit leaves the compiler, book, and circuit engine unchanged.
All 70 MarbleC course cases admit a unique checked partition of their 399
Marbly instructions into 256 dynamic source events (82 guards, 104 mutations,
70 halts). All 55,654 actual UMC crossings belong to those intervals, using the
existing independently compared full retained-state and ROM checkpoints.
Together with the sibling layer-audit on these same pinned sources, the
intervals extend to the corresponding VTech-Net crossing boundaries; helper
return contacts remain schedule-dependent and need not be assigned to the
same source statement that created the debt. The two Jump cases start at
Marbly, not MarbleC.

Each event stores its source character span, before/after encoded data,
instruction range, and UMC crossing range (half-open). Tests must determine
the guard over every compatible finite data image. Mutations may not write
unrelated bits or flip the same bit twice. The checker validates every dynamic
instruction, not just final output. Eight negative controls fail, including
two genuine executable faulty programs whose final output is nevertheless
correct (double frame flip; reversed branch that skips two flips).

Two extra probes accept a constant guard with zero instructions and a no-op
assignment with a read. An identical-branch example intentionally fails this
checker even though the compiler's result is correct: memoization removes
the guard and merges both continuations. Proving such elimination safe
requires a separate equivalence witness; the checker does not invent a
branch observation. Restrict claims to the audited examples and this witness
format. Parser and assembly decoder are shared; this is not a general compiler
proof, not a physical simulation, and not a stock VTech certificate.
