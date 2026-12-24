# VTech stock reconstruction (experimental branch)

Purpose: establish a faithful, physical realization of the shared-switch paper in **unmodified** Marble Rush parts, not a visually similar ideal device. The constitution remains authoritative. CAD, magnetic parameters, friction, masses, hinge stops and manufacturing tolerances are not supplied by the consumer manuals. A manual-constrained proxy is not a digital twin. No stock part is qualified by these simulations.

## Evidence register

All 24 existing VTech PDFs (224 pages, 6,064 displayed embedded-image occurrences) have been rendered locally; images and page bounding boxes are extracted by `src/extract-manuals.py`. A page rendering retains vector illustrations and inline images too. In addition, all 6 pages of the official 5296 build and all 24 pages of the official 5716 build were captured from the source PDFs using the web PDF renderer. These are **30 page images**, not original CAD or independently extracted original raster streams. `results/atlas-receipt.json` records document hashes, counts and screenshot hashes. We do not add hundreds of redundant copyrighted image files to Git; inspect the original PDFs or regenerate the atlas.

| Part | Direct source evidence | Missing evidence |
| --- | --- | --- |
| M-18 | 5194 build page 6 step 2-9 (M-18 + T-07, B-02, B-03); 5194 operating manual printed p7; [5296 exact build](https://www.vtechtoys.com/assets/images/default/brands/marblerush/529600_web_manual_build-1_level-1.pdf#page=4) step 1-3, final on p6. Narrow elevated inlet, widening green tilting bowl with curved end, yellow pivot housing. B-01/B-05 support; T-08 onward track in step 1-4. [Manufacturer gravity challenge](https://www.vtechtoys.com/marblerush/tip-and-swirl-set-challenges) photographs loading and tipping; adding a coin changes the balance. The coin is **not** part of our stock design. | Hinge axis and pivot geometry; empty balance; maximum travel; actual mass and diameter of each marble; load threshold on both orders; full discharge, automatic reset, repeated reuse. |
| M-56 | [5716 official construction manual p2](https://www.vtechkids.com/assets/data/products/%7B177B35F1-9A16-8112-E063-0A7104678112%7D/manuals/571600_Constuction_Plans.pdf#page=2): 2 M-56 units, 5 ordinary and 5 metal-core marbles. **p3 printed 02, middle-right side view explicitly depicts ordinary red marble falling and turquoise metal-core marble following the underside then exiting right.** This is stronger evidence than the product FAQ: actual material-dependent routing is the manufacturer's intent. Build 2-6 p12, 3-3 p16 and 3-14 p21 illustrate installation; the p21 grid locates the endpoint supports at F7 and I7, T-17 at the near drop. | Exact cross-section, magnet layout and attraction, clearances, surface friction, release condition, lower catch and repeatable high/low speed and mixed deliveries. The screenshot does not prove every arrival is caught or separated. |
| M-09 | Ultimate build guide p2 inventory, p4 step 2-2, p11 step 3-21; French operating manual wheel on p6. Existing UMC ferry has an approximate wheel. | Pocket count/shape, rotation rate, rim/entry/exit alignment, continuous loop behavior with both marble types. |
| M-61 | 5716 p3 left panel shows both marble types entering the multi-arm lift and exiting top. Candidate alternate lift. | Device actuation/energy source, cycle timing, geometry, motor behavior, mixed-load throughput. |
| Alternating T-lever | User observation of green lever in a pit: one inlet, two exits, alternate and retain. Current UMC TGate is a candidate proxy. | A molded stock ID and direct manual image or photograph establishing this exact mechanism. M-04 is an orange splitter; M-05 is not identified as the reported lever. Until found, do not claim a fully stock vocabulary. |
| T-14, T-08, T-17, T-07, T-04, B-01/B-02/B-03/B-05 | Inventory and connection diagrams in the above guides. | Measured spans, centerline height and slope, ports, cross-sections, clearances; reconstruction of printed assemblies before integrating computation. |

## Collision experiment protocol (first negative screen)

These are independent, preliminary physics fixtures in the same pinned Rapier 3D version as UMC. No observer controls a marble, resets a hinge or selects an exit. Model coordinates are unit cells; the provisional SI mapping (40 mm/cell, diameter = 0.5 cells) and mass values are *assumptions for the solver only*, not stock dimensions. The fixtures are not integrated into UMC's recursive component library yet. The geometry and force/weight parameters are explicit. External injection is part of the test fixture, not an autonomous cycle.

- `m18.mjs`: freely hinged widening tray with physical walls and lip; gravity and compound mass determine movement, joint stops constrain travel. Six assumed restoring mass ratios, ordinary/metal singles and both mixed orders, two gaps. 48 trials. No mixed trial achieved both discharges after second feed and empty reset; two mixed trials lost two marbles but released too early and did not reset. 18 trials ended away from rest. A crossing below the tray is logged, **not** asserted to be a correct stock exit.
- `m56.mjs`: initial rough slope and attractor model; 72 trials, no far-region event. A second fixture, `m56-sideprofile.mjs`, reflects the now-observed side elevation more closely (approximate 0.35 slope rather than 0.12) and shifts catch geometry. 96 trials; ordinary marbles crossed the near region in 30/48 trials, metal crossed it in 20/48, and no metal crossed the far region. Stronger attraction trapped some marbles at the near end. Some trajectories subsequently escaped, so a region crossing is **not** a successful catch or a material sorter proof. The force is a test model of material response, not measured stock magnetic force. Changes are preserved separately; neither pass nor failure establishes a theorem about the physical toy.

## Reproduction

From repository root (the pinned dependencies are already in package.json):

```sh
npm ci
python3 -m pip install pymupdf
python3 research/vtech/src/extract-manuals.py references/vtech /tmp/vtech-atlas
node research/vtech/src/m18.mjs > /tmp/m18.json
node research/vtech/src/m56.mjs > /tmp/m56.json
node research/vtech/src/m56-sideprofile.mjs > /tmp/m56-sideprofile.json
```

Complete time samples regenerate from the programs. Committed summaries preserve every trial's parameters, exit events and outcomes plus full-trace SHA256. The web-rendered pages are separately indexed, since direct PDF download from this execution environment timed out. The existing archive remains unchanged.

## Gate before claiming a stock digital twin

1. Identify the alternating lever and get top, side, underside views of the actual pieces with a scale (cell pitch independently measured). Record molding ID and kit revision. Measure actual ports and occupied cells in whole-cell coordinates.
2. For M18 use its real curved bowl and pivot center, measure empty tilt, loaded tilt, stop range, balance, each marble diameter and mass. Record natural tipping sequences without coins or manual intervention. Qualify retained single loads, all relevant mixed load orders, batch release with none left behind, empty return, immediate reuse.
3. M56: measure entrance/far end guides, actual magnetic material and pull vs gap; record approach and lower/far catches at different velocities and offsets. Run each material from the same feed, repeated mixed arrivals and deliberate jam tests. Reconstruct an actual 5716 installation, not an invented receiver.
4. Verify M09 or M61 lift and all transport handoffs. Use the measured geometry and ports in shared UMC Component/Composition definitions with physical backend and independent semantic contracts. Add regression and browser demonstrations only after qualification.
5. Assemble the three-sorter, three-lever, one-barrel room only after independent tests. Check all four old-bit/command cases, auxiliary-state restoration, immediate next calls, and no hidden external decisions. Keep simulations, real hardware observations, and formal theorems distinct.

Exact equivalence to the stock toy cannot be established by illustrations alone. The uniquely important new fact is the manufacturer's explicit M56 material-routing diagram; actual qualification remains open.
