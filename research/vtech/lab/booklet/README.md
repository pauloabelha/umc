# Canonical booklet laboratory

The root viewer is the course's executable atlas. The current [Fixed-Wiring PDF](../../papers/umc-course/Universal-Marble-Computer-Fixed-Wiring.pdf) links to its corresponding tabs; [chapters.json](chapters.json) points to the new page numbers. The previous paired INC/DEC tab retains a pinned link to the preceding edition, since it is not the new six-switch circuit. One UI covers 20 models: nine direct examples, including the new six-switch shared counter, plus eleven programmed lessons. The [Who flips A? story](../../papers/umc-course/DECJZ.html) is a separate, explanatory two-rocker animation, not the six-switch executor. A direct construction deliberately has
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

The earlier Shared INC / DEC tab uses the four-switch fixed wiring of pp. 11–13 of the previous edition. The new six-switch Shared INC / DECJZ tab uses pp. 44–46 and 54 of the Fixed-Wiring edition. The input selector chooses one public request at a time; the source replay also chains INC then DEC without resetting the retained store or helper state.

Run `test-fixed-wiring-browser.mjs` to verify eight six-switch requests and four story inputs at mobile and desktop widths, with current and pinned historical chapter links.
