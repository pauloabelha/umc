# A lower blind feed still separates the two routes

At 150 mm COM release height, all six cases passed: both intact detents
and the Long-track cut, at 960 and 1920 Hz. Each of the four higher
sampled heights also passed all six. At 120 mm the positive-detent
intact run missed all receivers at 960 Hz and took Short at 1920 Hz.
Both still passed the matched cut; their intact failures rule out using
120 mm in this fixture. See [frozen protocol](PROTOCOL.md) and raw
[36-run receipt](receipt.jsonl). The intact convergence criterion is
discrete outlet/flip agreement, not trajectory equality.

The original release was 260 mm. The lower passing point saves 110 mm
of **staged drop height** without requiring a new mechanical part.
At the existing equal station datum the previous conservative Z.Long
outlet head ceiling was −184.596 mm. Feeding this new 150 mm release
state from that outlet by a passive static path would still need
334.596 mm additional head. A lower station datum or power is still
necessary for this exact state; arbitrary moving inputs are untested.
In particular, no passive connection, repeating circuit, or stock
VTech solution was built.

Reproduce on the pinned checkout: `python3 replay.py /path/to/umc | cmp receipt.jsonl -`.
Unmodified local dependencies must be available to that checkout.
