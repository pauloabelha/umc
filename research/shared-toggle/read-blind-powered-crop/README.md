# Shorten the route instead of borrowing height

**Frozen gate passed** for the one original left launch in Rapier
at 960 Hz. The same marble crosses R, is raised by the same powered
ferry, enters the original B aperture and flips the same shared
rocker. This is the first R→B result in this series to meet the
unchanged 15 s gate and the predeclared safe entry check. It is not
a B→R return, a repeated caller loop, or a hardware claim.

| Checkpoint | Active F, simulated seconds | Shared hinge evidence |
|---|---:|---|
| Original read-left outlet | 0.836458 | right |
| Real powered rotor contact | 0.946875 | right |
| Real ferry crest | 4.194792 | right |
| Original B aperture | 12.796875 | right |
| Contact with the shared rocker after B | 13.282292 | right on first contact |
| Original blind collector mouth | 14.085417 | left |
| Stable left hold completed | 14.335417 | left throughout the hold |

The 15 s gate has 0.665 seconds of simulated margin. Directed B entry
has +Z speed 0.08710 m/s, vx=−0.00779 m/s, vy=+0.00380 m/s, with COM
offsets −6.049 mm lateral and +10.977 mm above the original inlet datum.
The original rotor-removed cut still reaches the identical R event
and then falls at 1.613542 s without reaching B or flipping back.
Its physical contact, decimated pose and final snapshots exactly match
the prior rotor-cut trace. The active read/rotor/crest snapshots also
match D exactly.

The only change is to shorten the outside planar corridor by 340 mm,
from about 1.552 to 1.212 m. The floor stays level: no power assist and
no sag/recovery in a bend. All four wide bends and the final narrow
bend use the original radii. Like D, F passes nominal fixed/swept
static screening except for the defined numerical-zero floor mate.
Measured translational energy at crest is 7.592 mm of head (the rounded
value in the protocol differs by 0.006 mm). Only one powered wheel is
present; the phrase about poses in the protocol freezes this wheel's
body and drive frames, not two wheels. Physical feasibility for actual
tolerances, supports and non-overlapping detachable fittings has not
been established.

**Next short engineering gate:** try this same ball's right-hand B
discharge into the previously staged right wheel. F's B mouth COM
differs from that old nominal incoming snapshot by +6.35 µm in x,
−4.46 µm in y and +14.19 µm over the sampled z plane; forward speed
is +0.00424 m/s larger. This suggests alignment, not a handoff
guarantee at the new elapsed motor phase. Keep fixed motors and compare
with the removal cut. A return around to R and serial increments
remain open.

Both static and full dynamic receipts replayed byte-for-byte.

```sh
sha256sum -c frozen.sha256
sha256sum -c receipts.sha256
./assemble.sh static | cmp - static.json
./assemble.sh physics | cmp - <(gzip -dc receipt.json.gz)
```
