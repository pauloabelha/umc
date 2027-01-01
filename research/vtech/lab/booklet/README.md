# The virtual booklet

[Open the book](https://umc-rust.vercel.app/) · [PDF](../../papers/umc-course/Universal-Marble-Computer-Fixed-Wiring.pdf) · [Papers](../../../../papers/README.md) · [Chapter map](chapters.json)

There are 29 lessons. A closed Loop starts at transport, nine direct boards start at UMC, one experiment revisits DEC at zero, three lessons isolate physical devices, and twelve programs start at MarbleC. The program and the direct circuit can compute the same function with very different machinery. The chapter selector keeps them separate.

## One page for every lesson

Choose a chapter from Contents. Components start in candidate physics when available and otherwise open in VTech semantics. Programs start in MarbleC. Add `&layer=physics` to a lesson link to open its physics tab directly. The first sentence describes what to try. Below the model, the playback row controls the active layer. View opens the camera tools on 3D stages. Run details contains the trace. Structure and Semantics inspect the same selected component. Each page also has wiring optimization, an explanation and sources.

[Layer availability](availability.mjs) follows the running interpreters and the connected experiments. All 29 lessons have VTech semantics. The 12 programs also have MarbleC and Marbly. The 25 boards and programs have a UMC view. Thirteen lessons can run candidate physics, including the underflow demonstration on DEC. The other 16 mark physics **Unbuilt**. Selecting it pauses the current run and shows only the [component interface](physics-panel.mjs), the missing handoffs and links to independent child experiments. Switch back to continue the paused run. Opening a child starts a separate lesson. The DECJZ board includes an extra merge in addition to the ten inside its two shared bits. In particular, the physical DEC demonstration cannot perform the DECJZ repair.

In Shared bit, choose **2 barrels** for the [UMC view](https://umc-rust.vercel.app/research/vtech/lab/booklet/index.html?lesson=direct-shared&layer=umc&returns=relay). Try Blind with each marble moving first. Switch to VTech semantics to see the four merges. For the original [one-barrel view](https://umc-rust.vercel.app/research/vtech/lab/booklet/index.html?lesson=direct-shared&layer=umc&returns=shared&inside=1), choose **Follow both marbles** in UMC. Each view retains its own run.

## A component owns its wiring

A [Component](../../../../src/assembly.js) declares named inlets, outlets and state. A leaf defines local contact. A composite supplies children and wires. Selecting a child in **Structure** makes **Semantics** inspect that same child. Choose a row to see its arrivals, state and exits, or select **Live** to run that node independently. Each inlet accepts ∅, B or C. A request protocol can further constrain legal combinations.

```js
const session = component.session();
const first = session.run({in: [{id: 'one', material: 'B'}]});
const second = session.run({in: [{id: 'two', material: 'C'}]});
```

This example assumes a port named `in` and two legal requests. A step is one round. A run admits its input once, gathers emitted marbles and stops at readiness or a round limit (512 by default). A circulating marble stays in flight at the limit. Continue with `session.run({})`. The session retains child state and occupied inlets. A held marble can be waiting while its component is ready for another arrival.

[The builder](library/physical-plan.mjs) follows declared connections through nested port aliases. `new VTechBuilder(component).semantic()` opens an independent session. Its physical plan lists the original placed parts, their connections, public sockets and missing placements. `.physics()` builds a Rapier world for a complete placement. The caller supplies the initial physical marble and observes its trajectory. The [optimizer](library/optimize.mjs) is a separate analysis. The builder never reroutes a wire.

The [browser test](test-generic-browser.mjs) gives the inspector an unfamiliar three-state wheel and a nested assembly. It also exercises the controls with three new inlets and three new type names. The [physical test](test-physical-plan.mjs) wraps every part of a closed loop in three nested components and checks that the same nine parts still complete a lap.

## How to read a run

Choose the initial state above the model. Editing it starts a new experiment. Below the model, **Inlet** and **Type** apply to the next request. Changing the inlet between requests preserves the live store and returning helpers. Choose **Run** to start, **Pause** to stop the clock and **Resume** to continue. **Reset** starts over.

[One control bar](controls.mjs) renders the actions and choices offered by each session. A single choice stays implicit. Inlet IDs and type names come from the component. The backend determines which requests are legal now. A change in readiness can narrow the choices without submitting a request. A running session locks its inputs. **More controls** (•••) exposes session-specific commands such as **Finish**, **One contact** or **Disconnect**. In the UMC view, **Run**, **Step** and **Finish** share one admission path, including when a crossing is only partly displayed.

On the programmed boards, a new request after HALT runs the body on the retained variables. For example, consumed loop fuel stays zero. Each view has its own execution boundary. Switching to the physics experiment never copies a semantic answer into a hinge.

**B** is the normal marble. **C** is the control marble. When a name could be ambiguous, the trace identifies the device and the marble separately. The visible rocker pose is the complement of the stored next-arm bit. Read the register at a completed exit or lap. A ripple through two rockers can temporarily show a third word.

| Crossing | Implementation and check |
| --- | --- |
| MarbleC → Marbly | [Source interpreter](reader-source.mjs), [compiler](../../papers/umc-course/engine/vertical-slices/compilers/marblec-to-marbly.mjs) and [ISA](../../papers/umc-course/engine/vertical-slices/engines/marbly.mjs) compare encoded stores. [Jump](forward-compiler.mjs) uses a bounded forward branch. Direct boards have no source or ISA. |
| Marbly → UMC | [Compiler](../../papers/umc-course/engine/vertical-slices/compilers/marbly-to-umc.mjs) and [CPU](../../papers/umc-course/engine/bit-cpu.mjs) check the instruction pointer, halt flag and retained data at each completed instruction. |
| UMC → VTech semantics | [Execution](model.mjs) compares every crossing and the whole store. [Ordinary rockers](rocker-net.mjs) traverse placed instances. [Shared rooms](audit/leaf-net.mjs) follow the named links through the barrel, levers, sorters and mergers. |
| VTech semantics → candidate physics | [Rocker board](m08/board.mjs), [returns](loop/README.md) and [isolated devices](mechanisms/README.md) measure directed exits, pose and readiness. Physics uses gravity, contacts, joints, drives and the modeled magnetic force. Observers can reject a run. They cannot move a body. |

## Inspect the parts

Open **Structure** to follow child instances down to a leaf. Use the path above it to go back. **Semantics** follows the selection and shows the ports, state and transition table for single, simultaneous and empty arrivals. **Wiring optimization** compares the whole chapter with its serialized transport plan. The [same contract](library/README.md) describes leaves and assemblies. Tables for the small components run the transition function. On Bit, **Try a support stack** changes the proposed mounting height and the color of the supporting cubes. Stock construction and the continuous physics trials have separate checks.

Where the installed model exists, both VTech views open with the kit exterior. The [M-08](m08/README.md), [return](loop/README.md) and [isolated devices](mechanisms/README.md) share the lab’s [molded plastic finish](appearance/plastic.mjs). Select **Inside** to expose a rocker. **Colliders** shows the surfaces used for contact. **Cubes** samples those surfaces. Select the active control again to restore the exterior. All three views follow the same named bodies. The printed details and shell dimensions are estimates from manuals and photographs.

On Magnetic sorter, inspect the amber **M-56** rail separately from the silver **T-17** bend and the blue **B-01** receiver. After dropping both marbles in physics, **Paths** compares their sampled positions. Changing the camera projects the same samples again. Reset clears the samples. The [clearance tests](../m56/README.md) check modeled flights against the display buckles.

The [view controls](view-toolbar.mjs) open on the whole assembly. Tap a part to focus, pinch or use **−** and **+** to zoom, and choose **Fit** to see the whole assembly again. These controls leave the simulation running at the selected speed.

On Shared bit, start with the [eight-wheel experiment](joint-room/README.md). You can also select the [19-wheel prototype](compact-room/protocol.md) or the [58-wheel reference](shared-physics/PROTOCOL.md). Changing installation starts a new experiment. Choose **Prepare** to load the resident B once. Select **L · Blind** and choose **Run** twice, waiting for the return each time. Repeat with **S · Branch**. **Bit**, **Barrel**, **Merges** and the individual return views isolate parts of the same installation. **Core** hides the returns. **All tracks** and **Fit** restore the full view. Preparing and running keep your chosen view. Tap a marble label to follow it. In physics the camera uses proximity, while **Observed contacts** reports actual plane crossings. In semantics the label identifies the last contacted leaf. **Max** advances the solver as fast as the worker allows.

With eight wheels, start at 0 and try **Branch** twice followed by **Blind** twice. Follow B through the lower receiver at X. [The receiver study](separation/README.md) reproduces the old misroute and tests a taller rim with a 5.2 g effective barrel balance. The [wheel and collector study](discharge/README.md) checks the current 8-, 19- and 58-wheel installations. Earlier results below apply to the profiles in their linked studies. Compare the [passive receiver tests](shared-physics/stability/PROTOCOL.md).

On [two-bit DECJZ](https://umc-rust.vercel.app/research/vtech/lab/booklet/index.html?lesson=direct-decjz&layer=physics), choose **Prepare** once to load a B into each barrel. Try **Run** at 00, then follow the same C through the two repairs. Both helpers must return before another request. Use **Max** for this long path. See [current measurements](discharge/README.md) for timing, rejected settings and physical limits, and the [connected board](connected/README.md) for the wiring.

In the other multi-room and compiled lessons, choose **View → Inside**. The [room microscope](appearance/room.mjs) fits the M-18 scoop and M-56 clips to the existing compact model. The T gates and level mergers retain their own shapes. **Geometry** shows the source solids, also used when WebGL is unavailable. The 20 dashed links in a room are logical connections. Their physical routes remain open.

## Circuits and evidence

| Lesson | Observable result | Limit of the evidence |
| --- | --- | --- |
| [Bit](m08/README.md) | [180 successive admissions across 18 worlds](m08/dynamics-receipt.json) produced the expected outlet and retained pose. | Central release. The original M-08 hinge, rails and stops are estimates. |
| [Loop](loop/simple.mjs) | One B or C circulates without a Bit. [44 records](loop/simple.jsonl) include three consecutive laps, a removed return and obstruction of each of nine joints on lap two in each model. | The continuous model closes with a 60 mm wheel rise. A supported stock layout still needs measured wheel and ramp interfaces. |
| [One-Bit Loop](compact/README.md) | The candidate completed 64 held-out laps with one shared lift. All 15 physical interventions prevented circulation. | Measure the enlarged rotor, Y, retaining rim, pitch, connectors and supports. |
| [Two-bit counter](loop/README.md) | The 13-wheel implementation completed 44 held-out laps. A two-lift plan awaits placement. | [Clearance](loop/receipts/clearance.jsonl) found 4 and 10 surface intersections. Supports, tandem plates and connector fit need physical dimensions. |
| INC, DEC and the DECJZ problem | [400 repeated drops](receipts/umc-neck-validation.jsonl) across both operations, all starting words and five offset pairs. [Port removals](m08/ports.jsonl) break the affected routes. A second ordinary DEC from underflow changes 11 to 10. | The high-bit capture bowl has an unmeasured neck. Ordinary DEC cannot restore zero by itself. |
| [Merge, M-18 and M-56](mechanisms/README.md) | The [isolated experiments](mechanisms/receipt.jsonl) record common outlet, mixed-pair discharge and material separation. | The downstream spiral misses arrivals, the tray can fail to rearm, and the sorter is sensitive to [arrival time](barrel-sorter-admission.md) and [lateral position](barrel-sorter-lateral-envelope.md). |
| [Barrel and receiver](m18/README.md) | The widened passive tray discharged 288/288 validation pairs. | The coupled sorter passed 94/95 attempts. In one failure both marbles took the control path. |
| [Shared bit · 8 wheels](joint-room/README.md) | Two passive Ys feed banks of five and three. Both poses completed Blind, Blind, Branch, Branch at all nine neighboring placements. Every one of 44 physical removals prevented success. | 16/18 short validation words and 3/4 stress words completed. X misroutes B. Both Ys and the return mounts need measurements. |
| [Shared bit · 58 wheels](shared-physics/PROTOCOL.md) | At merge4 the approach disappears. C reaches D on Branch, B on Blind. S0 or S1 separates them. Both starts completed Blind, Blind, Branch, Branch with a single B in the candidate physics model. | From D=1, SLSLSSLL fails on request seven and SSLLL fails on request four. Support, full interference tests, repeated use and exhaustive physical cuts remain open. |
| [Shared bit · 19 wheels](compact-room/protocol.md) | The same four logical returns have 54 transport leaves. Both starts completed Blind, Blind, Branch, Branch. Four independent physical first-wheel cuts broke the affected routes. | 5/10 longer and shorter test words completed. Grip, arm timing, custom interfaces, structural supports and repeated barrel retention remain open. |
| [Shared bit · 8 wheels](separation/README.md) | 58 requests across 10 retained sequences, including SSLL and seven consecutive Blind requests from each start. | The passive receiver joint, magnetic field and effective balance need measurement. |
| [Revised wheel and collector](discharge/README.md) | The component lifted both masses at every tested intake setting from 4 through 16 mm. The installed DECJZ completed all 14 nominal calls. | Altering release timing can make C take an unintended path even when Zero and the retained bits agree. |
| [Two-bit DECJZ](connected/README.md) | Two eight-wheel Shared Bits, five tracks and a common decrement outlet run in one gravity world. The [logical audit](audit/README.md) covers underflow repair. | The [earlier gate](receipts/umc-shared-room-physical-gate.json) records a predecessor. Track lengths, wheel fit and the return joints remain experimental. |
| Shared INC / DEC and shared INC / DECJZ | [Ideal contracts](audit/Boards.lean) and [mixed requests](audit/evidence/mixed.json) exercise the earlier four-switch board and the current six-switch board. The order of Blind and Branch entries selects the operation. | Same room obligations plus the inter-room connections, transport, support and timing. |
| [Programs](../../papers/umc-course/lessons) | Bit, Loop, NOT, AND, OR, NAND, IF, adder, Jump, INC, DEC and DECJZ execute through the real compiled network. | The room graph is a logical drawing. A complete physical CPU needs placed and tested rooms and transport. |

The [component checks](library/test.mjs) exercise nested material transitions and repeated requests. The [powered semantic check](library/test-powered.mjs) cuts all 209 reference wires and 125 prototype wires one at a time. The [audit](audit/README.md) covers 126 inputs under three schedules and 98,304 length-12 mixed request sequences. Its cuts cover all observed board outputs and all local room routes. Unvisited general CPU edges remain outside that experiment. The [physical research log](receipts/README.md) includes earlier candidates and negative runs. The original flat receipt files at the top of this directory describe the previous reader. Current measurements live with each experiment.

The [144-page edition](../../papers/umc-course/editions/2026-12-29/README.md) and all 29 lessons share [one generated page map](chapters.json). The RF-bit (58), read-first DECJZ (63) and reverse Shared Bit (97) execute their actual nested wiring. Edit the initial physical pose pairs, then run repeated requests. The UMC and VTech semantic views project top-level socket crossings and actual leaf contacts respectively from the same interpreter. The RF-bit exchange experiment runs both orders from 00. Dashed semantic wiring has no assigned elevations. The RF-bit now has a separate [connected experimental physics installation](rf-physics/README.md) that passes all eight start/operation pairs in nominal trials. Stock fit remains unverified. No new MarbleC/Marbly implementation is claimed; the other two new RF-based assemblies remain physically unbuilt. The older physical DECJZ remains separate.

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

[Live session observations](library/live-browser.txt) record one bounded semantic run per chapter on each screen size. Reproduce them by running `node test-component-panels-browser.mjs` from this directory against the built site. A running status means the component still has work or feedback in flight.

[Browser observations](library/browser.txt) record the chapter checks, interactive controls, drops and interrupted returns at 390 and 1440 pixels. The public browser command checks the [current parts lab](../../../../src/simulator/catalog.js) and all chapters. The earlier seven-instruction machine and logic demo were withdrawn before this edition. Their old assertions remain under `npm run test:browser:withdrawn` for historical builds. They fail on the current public pages.

For the slower physical grids, removals and independent validation, run `bash research/vtech/lab/booklet/check.sh --full`. [Loop's protocol](loop/PROTOCOL.md) gives the selection and validation rules. The [research archive](../../../../docs/RESEARCH-INDEX.md) and [proof registry](../../../verified-stack/README.md) distinguish the ideal theorems, software experiments and outstanding hardware obligations.
