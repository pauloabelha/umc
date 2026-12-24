# Editorial and mathematical review, 24 December 2026

These are new manuscripts about Marble Rush, not replacements for the
boundary-safety papers. Both title pages ask a question, and both explicitly
qualify the stock toy's status. The paper proves an ideal model, not a
completed physical build. The user may choose the anonymized LIPIcs version
for review; no submission has been made. The second PDF is a student
companion, not a second research claim.

Sources pinned to main 2f4d19b9d8f7de0ae236949ccd9462225a02a00f.
Ten native Lean files were checked byte-for-byte against main:
Counter, OneBarrel, OneBarrelBatch, OneBarrelNetwork, OneBarrelCapacity,
Full, Direct, Balance, Load, and Deps. Their existing proof scopes determine
the statements. In particular the conservation bound concerns a specified
overflow or sense output and a bounded-stock fixed-departure class, not
nonuniversality of every marble network. The room first-exit theorem allows
pending return on its private H route, and does not require a global reset.
The direct compiler preserves absolute head/tape; the fixed interpreter
decodes relative to the head. Capacity and halt are distinct.

Fresh independent replay of the original one-barrel replay.py and many.py
passed on Lean 4.24.0 and Python. See REPLAY-DEC24.txt. The 560 first-exit
histories are explicitly checked; four-call count uses dynamic programming.
The m=1..12 expanded discrete event graphs are finite enumerations; neither
they nor previous staged collisions certify the stock hardware.

Primary-source search found Bickford (2014), Pitt (2023), Ani et al. (2023),
Chalcraft and Greene (1994), Bond and Levine (2016), ARRIVAL (2017),
and the FSTTCS 2025 pinball model. Targeted searches for Marble Rush and
Turing universality did not identify a previous Marble Rush-specific
proof. This is a limited search, not a priority result. The contribution
is the concrete conditional component vocabulary/substitution plus the
obstruction and explicit ready-state simulation, not new abstract
shared-toggle machinery.

All 13 FUN and 22 student pages were independently rendered and inspected;
the final title/wording corrections were rebuilt, revised pages rerendered,
and both SHA256SUMS checked. Neither version makes a stock hardware claim.
