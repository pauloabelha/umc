# Guide-only restoration; blind release still fails

The exterior shared-rocker reference still passes both empty sweeps and
fails its first four read branches. Adding only the two offset guides
preserves **2/2** empty sweeps with no solver contacts, and gives
**32/32** consecutive valid reads (both detents and coupled/split).
No resetting the latch between reads; the ball is externally reintroduced.

Blind attempts contact both the rocker and collecting floor. In the four
coupled attempts they flip the read rocker; in the four split controls
they do not. All eight escape without crossing the independent blind
output. The BR and BBR fixtures therefore both stop at the first B;
there are four distinct initial bit/coupling conditions, each repeated
once across these words. No complete B→R or recurrence is claimed.

Run from checkout root:
```sh
D=research/shared-toggle/t-gate-guide-isolation
bash "$D/reproduce.sh" baseline | cmp - "$D/baseline.json"
bash "$D/reproduce.sh" guide > /tmp/umc-guide.json
gzip -cd "$D/guide.json.gz" | cmp - /tmp/umc-guide.json
```
