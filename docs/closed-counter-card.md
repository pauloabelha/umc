# Closed Two-Bit Counter (collision experiment)

Open `/simulator/?component=two-bit-counter-physical&mode=cpu`. This separate
experimental card runs live in the browser, not from a recording. The existing
`two-bit-counter` URL remains the route-only abstract circuit and still
cannot select physical execution. The new card is locked to the size, start
word 00 and 960 Hz Rapier time step qualified by the B fixture. It does not
skip or accelerate time: one UI physics frame advances the ordinary 16 solver
substeps. Wall-clock playback can therefore be slower on a low-frame-rate device.

The original marble enters at the low gate. The readout distinguishes
(1) the first observed and settled collector word, (2) the fourth powered
ferry crest, (3) the same reader aperture again, and (4) the next collector
word, counted only after 250 ms of bit stability. Live hinge state can show
an intermediate word during carry; the numbered increments cannot. The card
stops after eight validated increments or a mismatch, escape or missing
checkpoint. The mobile 3D view has a Follow marble control; its grid shows the
cell containing the sampled center, not a matched-port or full-sphere-fit claim.
Reset creates a new run; no marble reinsertion happens during a run.

The three-lane collector, four powered ferry components, passive inter-ferry
seams and final tapered return retain the exact ordered collision descriptors
of intact research candidate B. The product imports production model
components and does not read a receipt to execute. The geometry conformance
test checks a digest from B's research replay, the calibrated initial release,
all ordered collider bodies and return-waypoint data. Research floor-cut
controls remain in the research runners, not the public UI.

The fixture uses a calibrated physical mesh and mated physical port poses,
not a validated integer-lattice semantic traversal. It is about 3.1 metres
of return path at reference size, with modelled fixed supports and prototype
ferries. Actual connectors, rebuilds, measured friction and physical hardware
are not qualified. This is a finite two-bit counter, not universal computation.

## QA

```sh
npm test
npm run build
node scripts/test-closed-counter-full.js
npx vite preview --host 127.0.0.1 --port 5173
BASE_URL=http://127.0.0.1:5173 CHROMIUM_BIN=/path/to/chromium \
  SCREENSHOT_DIR=/tmp/counter-browser node scripts/test-closed-counter-browser.js
```

Verification on Chromium 158 production preview: mouse desktop 1280×900
and 390×844 touch emulation both observed 01 at 1.948 s, the fourth crest
at 17.206 s, the reader at 23.574 s and retained 10 at 27.029 s. Both checked
pause, reset, the sampled physical center and that the old card still
selects only Route model. Using actual browser RAF in SwiftShader the
second increment was visible after about 67 s and 58 s of wall time,
respectively; those are local test measurements, not device forecasts.
The existing four-viewport mobile regression passed. The full CPU
production-session replay confirmed all eight collector words, with the
same times as the pinned research reference and seven reentries.
The [verification receipt](../artifacts/closed-counter-card-verification.json)
records the measurements. No actual phone, Safari/WebKit or physical kit was tested.
