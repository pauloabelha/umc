# The Fixed Wiring Edition · 28 December 2026

[Open the PDF](https://umc-rust.vercel.app/book/Universal-Marble-Computer-Fixed-Wiring.pdf) · [Virtual booklet](https://umc-rust.vercel.app/) · [Previous edition](https://github.com/pauloabelha/umc/blob/69d10738c13dffd27cb54bfb67169461b91e8b01/research/vtech/papers/umc-course/Universal-Marble-Computer-Fixed-Wiring.pdf)

The opening problem is a machine with one ticket left. Two customers see the same final count. Only one gets a ticket. Page 60 returns to that experiment with two actual counterexamples from the simulated board.

## Rebuild

Use Node 24 with the repository dependencies installed and Python 3.12 with ReportLab 4.4.10 and PyMuPDF 1.26.6. Set `INTER_DIR` to a directory containing Inter_400Regular.ttf and Inter_700Bold.ttf and `DEJAVU_DIR` to the directory containing DejaVuSerif and DejaVuSansMono in regular and bold. The defaults are in [layout.py](layout.py). From the repository root run

```sh
edition=research/vtech/papers/umc-course/editions/2026-12-28
python3 -B "$edition/build.py"
python3 -B "$edition/verify.py"
npm run build
python3 -B "$edition/verify.py" --dist
(cd "$edition/../.." && sha256sum -c FIXED-WIRING-SHA256SUMS)
```

The PDF uses stable metadata. The checked-in images avoid GPU and antialiasing variation during a normal rebuild. A different font file or renderer can change the digest. After an intentional revision, inspect the rendered pages before renewing the digest.

## Where the examples come from

- [circuits.py](circuits.py) draws the direct lessons and checks the DECJZ diagram against all eight connections of the live board, including the public connections. Page 60 reads recorded port events and both successful and failed trials from the [wheel experiment](../../../../lab/booklet/discharge/README.md).
- [programs.mjs](programs.mjs) runs the reader’s program inputs, checks the source and compiled results and compares traces to the saved audit. [programs.py](programs.py) lays out the source, emitted instructions and state changes. The dedicated adder comparison on page 40 uses the two existing course images. The printed visits count one fresh execution per input.
- [reference.py](reference.py) reads both shared-register netlists, expands routes and builds the tables on pages 49, 57 and 58. [The audit](../../../../lab/booklet/audit/README.md) includes repeated admissions and three schedules.
- [relay.py](relay.py) draws page 61 from the live [two-barrel wiring](../../../../lab/booklet/relay/wiring.mjs). Its four table rows come from running [UMC contacts](../../../../lab/booklet/relay/semantic.mjs) to the ready boundary, including the return of the same helper. The [Lean model](../../../../../shared-toggle/universality/Relay.lean) stores the next arm, the complement of the displayed pose.
- [verify.py](verify.py) checks page numbers, bookmarks, internal destinations, lesson links against [chapters.json](../../../../lab/booklet/chapters.json), text boxes, glyphs and repository paths. With `--dist` it checks built destinations and the PDF bytes. Third-party URLs receive a syntax check only.

To refresh the eleven 3D plates, serve the production build with `npm run preview` and run the following in another shell. [capture.mjs](capture.mjs) uses Playwright, Chromium and ImageMagick 7. Supply `CHROME_BIN` for a system Chromium and `UMC_URL` to change the preview origin. Inspect the exports before replacing the plates.

```sh
edition=research/vtech/papers/umc-course/editions/2026-12-28
OUT="$(mktemp -d)"
echo "$OUT"
OUT="$OUT" node "$edition/capture.mjs"
```
