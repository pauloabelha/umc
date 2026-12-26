# Canonical booklet laboratory

The root viewer is the course's executable atlas. Each tab uses [chapters.json](chapters.json) to link the exact course pages; the [linked PDF](../../papers/umc-course/Universal-Marble-Computer-Interactive.pdf) links back to each tab. One UI covers 19 distinct
models: eight direct component examples (rocker, rocker loop, shared
switch, modulo-four counter, INC, DEC, DECJZ, paired INC/DEC), plus the eleven programmed
lessons from the 54-page booklet. A direct construction deliberately has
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

## 3-D, top view and native leaf microscope

The whole-circuit view is an orbitable 3-D logical schematic of the exact
outlet relations, with a top projection of the same anchors. Select a
room, zoom, orbit, or follow the actual control token. For the small
direct circuits, expand the full circuit into native device sites and
merger nodes; all 20 local links per room plus every inter-room outlet
relation are present. Larger compiled cases use room-level LOD and
expand the selected room. These are logical sketches, NOT placed tracks.

The native microscope uses the existing source component models from
`crystal-room-3d.mjs`: only their logical visual placement is compacted,
and every associated mouth is translated with its part. The exact
20 native connections end at these named mouths. Unqualified transport
is drawn as dashed logical links, never solid fictitious lifts or rails.
Top/orbit and voxel/part modes share the same modeled-owner manifest;
unbuilt routes never enter voxel accounting. Boundary ports are points,
not fake components. The pose shown for a retained data/phase lever is
the complement of the stored next-arm coordinate. The local contact
and global cursor are observed from the same execution, including idle
helper contacts; the camera never controls simulation.

Actual stock geometry and mechanical fit remain open. Run
`node research/vtech/lab/booklet/test-room-geometry.mjs` and
`CHROME_BIN=... node research/vtech/lab/booklet/test-3d-browser.mjs`
against the built preview. The separately archived model test still
checks every declared input without rendering.

The new Shared INC / DEC tab uses the four-switch fixed wiring of pp. 11–13. The input selector chooses one public request at a time; the source replay also chains INC then DEC without resetting the retained store or helper state.
