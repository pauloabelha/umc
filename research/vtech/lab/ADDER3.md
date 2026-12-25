# Three-bit adder demonstrator

Inputs A and B each range over 0…7. The public result is the four-bit
word consisting of the actual final carry exit and the three retained
B bits. The input A storage and every auxiliary marker restore to their
ready template. Setting inputs is explicit initialization, not a hidden
execution operation. The "Run to exit" control repeats the same native
contact steps; it has no arithmetic shortcut.

The existing ripple generator (ripple-alu.mjs, width = 3) elaborates three
34-site cells, 102 sites and 306 wired outlets. Its actual flattened word
contract is PriorArt.RippleWord.word_first and arithmetic, as documented
in RIPPLE-WORD.md; executable correspondence for all widths 1…24 was
previously audited. This page does not introduce a new Lean theorem.

The runtime independently checks one ideal switch transition against
OneBarrelNet.step, publishing every recorded native contact in order.
Displayed retained bits and the control cursor are advanced by those
events; the ideal transition is a comparison, never an update of the
native machine. Any observed failure rail or disagreement is an error.
The completed result decodes the retained bit weights and the carry
exit, not the initial operands.

Reproduce: node research/vtech/lab/test-adder3-engine.mjs

640 exhaustive cases (all 64 operand pairs, ten seeded contact schedules
each), 75,840 ideal traversals, 530,508 actual native contacts, 372 owed
at exit. Every final bit (including auxiliary bits) matches the specification;
contacts + debt = 7 × traversals. Cutting the two low-to-middle carry
wires changes the observed 1+1 result.

Browser test: test-adder3-ui.mjs checks 7+7=14, 0+0=0, 1+7=8,
contact stepping, single-switch stepping, both cell representations,
follow/pin, and the absence of fabricated route solids from the part view.
The 714 primitive markers correspond to seven conditional L1 sites at
each actual switch. They are **not** a placed stock VTech assembly.
Physical L0 routing and stock qualification remain open. The optional
model inventory does not render provisional routes.

## 3D-first observability

The front panel renders the complete 714-leaf conditional L1 netlist in
an orbitable logical lattice with one injective leaf identity per
(site, role). The 3D lattice, top projection and close-up silhouettes
observe the same state and cursor. Pinch/zoom and tap-to-focus are
camera operations, not computation. The optional last-wire annotation is
a dashed logical edge, not a track or part. The detailed source model
inventory is a front-panel tab, with no proposed transport geometry.
No L0 assembly is implied by these representations.
