# First physical return and second increment

**8/8 intact** pass the frozen one-return gate across all four starts at
960/1920 Hz. **8/8 floor cuts** preserve the four crests but stop in the long
eastbound run before the reader or a second completion. All 16 records are
inside the pinned prefix bounds. Five of eight positive prefixes are byte
identical to the preceding four-tier fixture; the others pass the fixed
comparison tolerances. The returned ball crossed the original low reader
at +7.616…+7.640 mm across the tray center at 23.574…28.607 s; the confirmed
second collector outputs were at 27.023…30.080 s. Two increments in one
release gave 00→01→10, 01→10→11, 10→11→00, and 11→00→01. The second state was
held for at least 250 ms in each run. This is a single autonomous return,
not a result about eight loops, repeated motor phase, hardware, Lego/VTech
interoperability, or universality.

See [DESIGN](DESIGN.md) for the route, frozen [PROTOCOL](PROTOCOL.md),
[summary](summary.json) and [static screen](clearance.json). From this directory:

```sh
sha256sum -c frozen.sha256
PREFLIGHT=1 node replay.mjs ../../.. | python static.py | cmp clearance.json -
node replay.mjs ../../.. > /tmp/umc-taper.json
gzip -dc receipt.json.gz | cmp - /tmp/umc-taper.json
node summarize.mjs /tmp/umc-taper.json | cmp summary.json -
```

Rapier 0.20.0, Node 24.24.0. Full repository `npm test` 138/138; `npm run build`
passed with the existing chunk size warning. No product or Lean files changed.
