# Recompute the complete staged return at a lower entry height

Lowering the blind entry from 260 to 150 mm passes the discrete
staged test: the 64 full four-call histories and matched cut in both
rates preserve the 260-mm run's outlets, branches, and rocker flips.

It does not close the two-leg return. At 150 mm, replay measures
a generous sampled head ceiling of −18.465 mm at YA.Common
and +12.533 mm at ZB.Common (128 passages of each). Raising the
respective arrivals to their staged rest states at 150 and 73 mm
would require 228.932 mm of additional head in total even with
lossless transfer. This uses the same bracketing convention as
[the original audit](../return-cycle-head/README.md). Equivalently,
Z minus Y datum would have to be ≤ −168.465 mm and ≥ 60.467 mm.
No whole-cell station translation can meet both. As with the previous
screen, the numbers concern sampled states, not independently
converged real-world energy bounds.

Lowering an entry saves 110 mm of drop but only ~66.68 mm of net
head shortfall: it leaves less mechanical energy at downstream
exits. The earlier fixed-head sensitivity (185.61 mm) understated
the deficit by ~43.32 mm for this measured rerun. No real connector
or new physical claim is implied. A powered transport or qualified
moving receiver is the next distinct experiment.

Reproduce: `bash reproduce.sh /path/to/checkout | cmp receipt.json -`.
Pinned 53ec1d0 must be present in that checkout with local node
dependencies; it is archived to a disposable directory. The 260-mm
data are authenticated against the original archived trace after
stripping observer fields.
