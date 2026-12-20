# One additional blind entrance from an explicit nested Fig. 12

Starting with the flattened Fig. 12+15 wiring, duplicate its public
blind A tunnel with a second independent Fig. 15 pair Y0/Y1. This adds
two physical primitives, not a branch oracle. At public boundaries both
Y bits, like both X bits, are solid. The two P bits alone encode the
logical data bit (redundantly).

Changes to the old wiring (all other destinations remain fixed):

| Source | Destination |
| --- | --- |
| new public C | Y0.line |
| old A-public exit wire (X1.switch dashed) | Y1.line |
| Y0.line out | Y1.switch |
| Y1.line out | Y0.switch |
| Y0.switch solid / dashed | Y0.line / public C |
| Y1.switch solid / dashed | P0.line / public A |

The surviving branch reads the old bit and toggles in two primitive
transits. B is unchanged at six, and A and C each take ten.
The blind entrances select their own fixed exit regardless of data.
The public contract restores all four auxiliary bits and complements
both payload bits. Lean verifies that every earlier prefix ends at an
internal physical port. No fresh abstract action or runtime reset.

This is the duplicate-line step used before the lateral series
composition of Ani et al. Fig. 13, not all of Fig. 13: Fig. 14 consumes
three switches and three lines. The available special case could also
produce a nondestructive branch by wiring the old-0/old-1 exits through
two separate blind lines, leaving the third free as a toggle line.
That additional configuration is not built in this artifact.

`lake build` with Lean 4.24.0. `transition` is axiom-free;
`noEarlyExit` uses only standard Lean axioms. No claim about physical
handoffs, size optimality, or universality.
