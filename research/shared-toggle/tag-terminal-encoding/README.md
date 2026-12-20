# Singleton words enter a blank ray

The prior capped sweep did not show divergence. For the same four fixed source
rules and exactly the four singleton inscriptions (including the explicit
halt letter), the pinned 7×4 table reaches q2 with its entire forward ray
blank. The first certificates occur at moves **4, 40, 182 and 252**. Each
head is at index 35 and every nonblank index is <35. The receipt gives
the full nonblank prefix for each. Neither an actual halt nor a positive
canonical ready image precedes the certificate.

Thereafter q2 reads blank and executes `yR2`: mark this location, move
right and stay in q2. The whole next ray is still blank. Thus no finite
number of additional steps reaches a halt or a ready image (which
requires the current symbol y). On a finite sufficient-prefix implementation
the right boundary is eventually reached, as exhaustion, not acceptance.

`BlankRay.lean` proves the generic implication by induction on the exact
local branch. The parent table entry is cross-checked by `verify.py`; the
Python replay, not Lean, checks the four concrete prefixes. The theorem
does not state that every singleton in every encoding reaches this branch.
This is abstract evidence only, not a new marble assembly.

## Consequence for using a universal source

A source reduction that ever presents any of these four singleton inscriptions
as a terminal success cannot be implemented by the pinned interpreter unchanged.
Woods and Neary, [On the time complexity of 2-tag systems](https://tilde.ini.uzh.ch/users/tneary/public_html/WoodsNeary-FOCS06.pdf#page=4),
Def. 1, explicitly allow short-word stopping among other conventions.
Invoking their 2-tag universality theorem alone does not provide a reachable
length invariant or an explicit-stop compiler for this interpreter. Neary
and Woods' [Four Small Universal Turing Machines](https://dna.hamilton.ie/assets/dw/NearyWoods-FI09.pdf#page=6)
does exhibit a distinguished halt-state symbol in a universal **bi-tag**
simulation (Lemma 2.2), but bi-tag productions have a different consumption
rule, so this is not a drop-in reduction. A general solution still needs
an independently justified encoding (including output and termination)
or an explicit short-word handling mechanism.

## Replay

From this directory with the pinned Lean toolchain on PATH:

```sh
sha256sum -c frozen.sha256
PYTHONDONTWRITEBYTECODE=1 python3 verify.py /path/to/umc | cmp - receipt.json
lean BlankRay.lean
```

Lean axiom audit: `propext`, `Quot.sound` only for `visit_blank`.
