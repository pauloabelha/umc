# Canonical booklet laboratory

The root viewer is the course's executable atlas. Each tab uses [chapters.json](chapters.json) to link the exact course pages; the [linked PDF](../../papers/umc-course/Universal-Marble-Computer-Interactive.pdf) links back to each tab. One UI covers 18 distinct
models: seven direct component examples (rocker, rocker loop, shared
switch, modulo-four counter, INC, DEC, DECJZ), plus the eleven programmed
lessons from the 51-page booklet. A direct construction deliberately has
no fabricated source or assembly. A programmed lesson uses the pinned
course's MarbleC→Marbly and Marbly→UMC-IR→VTech-Net compilers; Jump
starts at Marbly as in the book.

Only the actual OneBarrelNet and ideal switch engines advance execution.
The viewer steps the native executor one call at a time, captures all
actual local contact events in order, and displays every contact before
advancing to the next call. Each call independently compares the entire
retained store, output and cursor; completed CPU instructions also
compare with the independent ISA. The visible value is decoded from the
last completed boundary, never predicted from the lesson answer.
The browser adapter implements only the two strict assertion operations
used by the imported compilers; Node verification retains native assertions.

The overview is a logical switch-ID grid, NOT a physical floorplan.
The contact microscope projects the existing conditional room route
coordinates; markers indicate exact sampled event positions, not a
rigid-body trajectory. Stock compatibility, support, lift implementation,
and continuous assembly remain open. Historical geometry and manually
preset truth-table demos remain available under the explicitly labeled
historical link. They are not a second definition of the booklet gates.
The separate Marbly-8 computer observatory is linked in the header. It is not the course’s bounded bit-CPU examples. Previous research/papers remain intact.

Run:
```sh
node research/vtech/lab/booklet/test.mjs
npm run build
python -m http.server 5197 --directory dist
# in another terminal:
CHROME_BIN=/path/to/chromium node research/vtech/lab/booklet/test-browser.mjs
```
