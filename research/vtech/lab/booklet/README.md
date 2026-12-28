# The virtual booklet

[Open the book](https://umc-rust.vercel.app/) · [PDF](../../papers/umc-course/Universal-Marble-Computer-Fixed-Wiring.pdf) · [Papers](../../../../papers/README.md) · [Chapter map](chapters.json)

There are 25 lessons. Nine direct boards start at UMC, one experiment revisits DEC at zero, three lessons isolate physical devices, and twelve programs start at MarbleC. The program and the direct circuit can compute the same function with very different machinery. The chapter selector keeps them separate.

## How to read a run

Choose the initial bits before admitting a marble. Reset or a change of input starts a new experiment. A further drop retains the live store and the returning helpers. On the programmed boards, a new request after HALT runs the body on the retained variables. For example, consumed loop fuel stays zero. Each view has its own execution boundary. Switching to the physics experiment never copies a semantic answer into a hinge.

**B** is the normal marble. **C** is the control marble. When a name could be ambiguous, the trace identifies the device and the marble separately. The visible rocker pose is the complement of the stored next-arm bit. Read the register at a completed exit or lap. A ripple through two rockers can temporarily show a third word.

| Crossing | Implementation and check |
| --- | --- |
| MarbleC → Marbly | [Source interpreter](reader-source.mjs), [compiler](../../papers/umc-course/engine/vertical-slices/compilers/marblec-to-marbly.mjs) and [ISA](../../papers/umc-course/engine/vertical-slices/engines/marbly.mjs) compare encoded stores. [Jump](forward-compiler.mjs) uses a bounded forward branch. Direct boards have no source or ISA. |
| Marbly → UMC | [Compiler](../../papers/umc-course/engine/vertical-slices/compilers/marbly-to-umc.mjs) and [CPU](../../papers/umc-course/engine/bit-cpu.mjs) check the instruction pointer, halt flag and retained data at each completed instruction. |
| UMC → VTech semantics | [Execution](model.mjs) compares every crossing and the whole store. [Ordinary rockers](rocker-net.mjs) traverse placed instances. [Shared rooms](audit/leaf-net.mjs) follow the named links through the barrel, levers, sorters and mergers. |
| VTech semantics → candidate physics | [Rocker board](m08/board.mjs), [returns](loop/README.md) and [isolated devices](mechanisms/README.md) measure directed exits, pose and readiness. Physics uses gravity, contacts, joints, drives and the modeled magnetic force. Observers can reject a run. They cannot move a body. |

## Inspect the parts

Both VTech views open with the kit exterior. The [M-08](m08/README.md), [return](loop/README.md) and [isolated devices](mechanisms/README.md) share the lab’s [molded plastic finish](appearance/plastic.mjs). Select **Inside** to expose a rocker. **Colliders** shows the surfaces used for contact. **Cubes** samples those surfaces. Select the active control again to restore the exterior. All three views follow the same named bodies. The printed details and shell dimensions are estimates from manuals and photographs.

In shared and compiled lessons, the [room microscope](appearance/room.mjs) fits the M-18 scoop and M-56 clips to the existing compact model. The T gates and level mergers retain their own shapes. **Geometry** shows the source solids, also used when WebGL is unavailable. The 20 dashed links in a room are logical connections. Their physical routes remain open.

## Circuits and evidence

| Lesson | Observable result | Limit of the evidence |
| --- | --- | --- |
| [Bit](m08/README.md) | [180 successive admissions across 18 worlds](m08/dynamics-receipt.json) produced the expected outlet and retained pose. | Central release. The original M-08 hinge, rails and stops are estimates. |
| [Loop and counter](loop/README.md) | One ball returns through stacked M-09 lifts. Held-out runs completed 36 and 44 laps. Removing the active return prevents a lap. | [Clearance](loop/receipts/clearance.jsonl) found 4 and 10 surface intersections. Supports, tandem plates and connector fit need physical dimensions. |
| INC, DEC and the DECJZ problem | [400 repeated drops](receipts/umc-neck-validation.jsonl) across both operations, all starting words and five offset pairs. [Port removals](m08/ports.jsonl) break the affected routes. A second ordinary DEC from underflow changes 11 to 10. | The high-bit capture bowl has an unmeasured neck. Ordinary DEC cannot restore zero by itself. |
| [Merge, M-18 and M-56](mechanisms/README.md) | The [isolated experiments](mechanisms/receipt.jsonl) record common outlet, mixed-pair discharge and material separation. | The downstream spiral misses arrivals, the tray can fail to rearm, and the sorter is sensitive to [arrival time](barrel-sorter-admission.md) and [lateral position](barrel-sorter-lateral-envelope.md). |
| [Shared bit and DECJZ](audit/README.md) | At merge4 the inlet disappears. C reaches D on a Branch visit. B reaches D on a Blind visit. S0 or S1 sorts the material after D, and the phase levers remember the meeting. | Seven active sites and five mergers per room. The [room gate](receipts/umc-shared-room-physical-gate.json) remains open. |
| Shared INC / DEC and shared INC / DECJZ | [Ideal contracts](audit/Boards.lean) and [mixed requests](audit/evidence/mixed.json) exercise the earlier four-switch board and the current six-switch board. The order of Blind and Branch entries selects the operation. | Same room obligations plus the inter-room connections, transport, support and timing. |
| [Programs](../../papers/umc-course/lessons) | Bit, Loop, NOT, AND, OR, NAND, IF, adder, Jump, INC, DEC and DECJZ execute through the real compiled network. | The room graph is a logical drawing. A complete physical CPU needs placed and tested rooms and transport. |

The [audit](audit/README.md) covers 126 inputs under three schedules and 98,304 length-12 mixed request sequences. Its cuts cover all observed board outputs and all local room routes. Unvisited general CPU edges remain outside that experiment. The [physical research log](receipts/README.md) includes earlier candidates and negative runs. The original flat receipt files at the top of this directory describe the previous reader. Current measurements live with each experiment.

The printed edition remains unchanged. Three embedded links on pages 12, 14 and 57 open related older lessons. Use the chapter selector for Merge, Barrel and Shared INC / DECJZ. The four-switch example links to the earlier edition. Compiled DEC is an additional example.

## Reproduce

From the repository root, use Node 24, Lean 4.24.0, gzip and Chromium. Run the browser suite with the preview server running in another terminal. Set `CHROME_BIN` if using a system browser and `UMC_URL` for a different origin.

```sh
npm ci
npm test
npm run test:booklet
npm run build
npm run preview
```

```sh
UMC_URL=http://127.0.0.1:4173 npm run test:browser
npm run test:booklet:browser
```

[Browser observations](audit/evidence/browser.txt) record the chapter checks, interactive controls, drops and interrupted returns at 390 and 1440 pixels. The public browser command checks the [current parts lab](../../../../src/simulator/catalog.js) and all chapters. The earlier seven-instruction machine and logic demo were withdrawn before this edition. Their old assertions remain under `npm run test:browser:withdrawn` for historical builds. They fail on the current public pages.

For the slower physical grids, removals and independent validation, run `bash research/vtech/lab/booklet/check.sh --full`. [Loop's protocol](loop/PROTOCOL.md) gives the selection and validation rules. The [research archive](../../../../docs/RESEARCH-INDEX.md) and [proof registry](../../../verified-stack/README.md) distinguish the ideal theorems, software experiments and outstanding hardware obligations.
