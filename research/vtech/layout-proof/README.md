# Constructive 3D routing, conditional on real transport parts

This is a centreline result, not a stock VTech proof. After inserting
binary merges for fan-in, each point-to-point edge owns two distinct
integer x socket columns at z=0. The outward leg lies on y+z=H; the
inward leg on y=z+4. Each connection owns a unique positive z lane; its
crossing segment descends between those surfaces. Unique columns, unique
lanes and strict surface separation prevent centreline intersection.
DepthLanes.lean formalizes this separation, establishes endpoints and
unit downward/horizontal progression, and checks that all individual
route segments lie in their region. No custom axioms or sorry. Reproduce
with Lean 4.24.0: lean -DwarningAsError=true DepthLanes.lean.

The JS compiler in ../lab/vtech-layout.mjs factors each multi-input
destination into explicit binary merges and validates every original
wire by chasing those merge outputs; then it emits compressed integer
segments. The older height-band construction is preserved. The
depth-lane construction dramatically shrinks height and energy budget
but is still extravagant: for the 944-site CPU, height-band extent
37,768 × 47,021,557 × 5 vs depth-lane 37,768 × 56,317 × 15,105 cells.
This is not an optimized physical fit or an actual parts bill. Each
site needs the same real switch contract and 5 oriented socket adapters,
with powered lift, descending ramps, compatible merges, reliable catches,
support and clearance. Physical-ready is false until they are qualified.
The one-marble model excludes interference from local helper marbles;
the latter have separate room contracts, not shared arbitrary tracks.

User workbench connects MarbleC, Marbly, UMC and this conditional export.
Source and assembly compile independently of geometry. A Marbly edit
invalidates source variable correspondence. Fixed topology fingerprint is
independent of loaded program; ROM bit image is explicit, the local S/L
rule never reads the source or assembly. The export contains original
initial retained bits and the topology with unresolved contracts, not
fabricated VTech meshes. Physical UMC intentionally disabled.
