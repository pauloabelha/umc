# One release, eight increments

**8/8 intact runs passed.** The same marble completed eight consecutive
increments in the [tapered counter](../counter-first-return-taper/DESIGN.md).
All four starting words worked at both integration rates. That gives 64
increments, 56 returns to the low reader and 16 overflows in CPU collision
simulation. The target ends 250 ms after increment eight.

**8/8 matched cuts passed.** Removing the floor from the long eastbound
grade left all four powered lifts working. The marble reached the start of
the grade and fell in every control. None reached the reader a second time.

| Initial word | Measured words at the collector, both rates | Eighth exit at 960 Hz | Eighth exit at 1920 Hz |
| --- | --- | ---: | ---: |
| 00 | 01 10 11 00 01 10 11 00 | 179.456 s | 178.721 s |
| 01 | 10 11 00 01 10 11 00 01 | 177.073 s | 180.023 s |
| 10 | 11 00 01 10 11 00 01 10 | 178.992 s | 179.044 s |
| 11 | 00 01 10 11 00 01 10 11 | 178.049 s | 180.049 s |

## Follow one carry

Start at 00 and follow the 960 Hz run. The first increment leaves 01 at
1.948 s. Four powered wheels bring the marble up. Gravity brings it around
the bends and back through the original reader at 23.574 s. At 23.774 s
the low rocker tips and the two bits briefly show 00. The high rocker tips
at 24.672 s. The marble leaves by the high-left lane and passes the
collector at 27.029 s with 10 retained. This is why the completed count
is read at the collector. Counting every rocker movement would have
reported a spurious intermediate zero.

## Evidence and limits

The [protocol](PROTOCOL.md), [fixture adapter](fixture.mjs) and
[observer](replay.mjs) were [pinned](frozen.sha256) before the first run.
The adapter checks the original source digest, reuses its assembly through
the single physical release and replaces the short observation loop. An
independent [checker](verify.mjs) predicts the lanes and words afterward.
All 16 runs reproduce the archived prefix crossings at the same ticks with
the same offsets and velocities. Each intact run has 100 directed
crossings, eight 250 ms hold checks and twelve observed rocker sign changes.
No state changed from the measured output lane through the next reader
or final hold. Reader offsets ranged from +7.601 to +7.649 mm. No measured
crossing lay within 0.5 mm of an aperture limit.

The [receipt](receipt.json.gz) contains the time brackets, offsets,
velocities, word changes as `[tick, word]`, holds and terminal sample for
each trial. The [summary](summary.json) uses integer words and ticks.
Divide tick by Hz to get simulated seconds.

This qualifies bounded cycling at the nominal launch and motor settings.
It leaves indefinite operation, robustness to perturbations, kit assembly
and a physical build open. The [static screen](../counter-first-return-taper/clearance.json)
still reports overlaps at the modeled joints. The public counter lesson
and the two-inlet shared-switch experiment use different assemblies.

## Reproduce

From this directory, audit the archived data and run the negative tests.

```sh
set -eo pipefail
sha256sum -c frozen.sha256
node summarize.mjs | cmp - summary.json
node --test verify.test.mjs
```

For the full run, install the repository dependencies with `npm ci` at
the root. With Node 24.24.0, Rapier 0.20.0 and Python 3, return here and run

```sh
set -eo pipefail
out=$(mktemp -d)
bash run.sh "$out"
cmp "$out/summary.json" summary.json
cmp <(gzip -dc "$out/receipt.json.gz") <(gzip -dc receipt.json.gz)
```

The script repeats the original static screen before loading. By default
it runs four independent worlds concurrently. Set `JOBS=1` to run serially.
