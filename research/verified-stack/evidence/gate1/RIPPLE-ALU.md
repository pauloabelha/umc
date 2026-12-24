# Gate 1 exploration: in-place ripple addition over explicit S/L circuits

**Status:** a finite, exact one-bit blueprint and checked local contract;
an executable wider composition with exhaustive bounded testing. Not a
closed Gate 1, not a general RippleALU, not yet a Reg/CPU integration,
not stock VTech geometry.

## One-bit cell

A pair consists of two shared switches with crossed L outputs: either
entrance flips both retained bits before branching on one old bit. Equal
copies are the ready-state representation of one logical data bit.
The cell has one such pair for operand A, and one for operand B, and
30 auxiliary S/L sites for two caller-return contexts. These implement
the existing `bit-cpu.mjs` shared-bit read/restore scheme using the
`Builder.pair` and `Builder.duplicate` primitives. Neither operand is
looked up by the host during execution.

Input carry c is physically represented by the chosen inlet (21 for
carry 0, 33 for carry 1 in the one-cell circuit). A read stores its caller
in two one-hot marker banks, traverses the *same* data pair, scans the
bank chosen by A's old-bit branch, clears both markers, and restores A
through a caller/result-specific return. All reusable auxiliary pair
orientations are then as initialized. Depending on the literal exit wire:

* c=A=0: B remains untouched; carry-0 exit.
* c=A=1: B remains untouched; carry-1 exit.
* c differs from A: the marble traverses B's shared pair, complementing
  its bit, and B's old-bit outlet becomes the carry.

Thus B is updated in place to (A+B+c) mod 2, A is preserved, and carry is
the exit rail for floor((A+B+c)/2), with no native operation during a
primitive traversal. The two negative JavaScript cursor labels -2 and
-3 **denote carry 0 and carry 1 for this component**, unlike the terminal
convention of the CPU. Label -4 is explicitly invalid/failure.

A ready cell is specified by the four operand sites and the exact
initialized auxiliary template. The proof checks the *entire* retained
array on the first exit. It derives the exact crossing count

    N(A,c) = 36 + 12*c + 2*(A xor c),

with exactly N/2 S and N/2 L calls. In the conditional one-barrel model
the required room-contact cost is 2*S+12*L=7*N. Actually executed contacts
plus the change in residual debt equals that required cost; not a
measurement of wire transport, lift cycles, physical energy or time.

## Composition and current limitation

`rippleBlueprint(w)` allocates 34w independent S/L sites in disjoint
34-site intervals, from most significant digit to least. Every local
carry outlet is wired to its actual next digit's carry inlet. The only
public entries are the least-significant digit's two inlets; the only
successful exits are the most significant digit's two carry outlets.
No carry arithmetic chooses routing at runtime: the executor runs only
`crossSL`. The pure reference calculation is in the test.

For each observed trace the predicted sum of local costs is

    sum_i [36 + 12*c_i + 2*(a_i xor c_i)],

where the arithmetic carry recurrence specifies c_i in the oracle. Bounds
36w–50w follow from that expression. This is verified for tested widths
and inputs, **not yet a kernel theorem about the parameterized flattened
network**.

The representation is *not* the independent Gate 1 Reg(1) worker's
six storage sites (three synchronized data pairs, separate R/W0/W1
interfaces). This cell stores each operand in its own two-site pair;
a wider Reg/ALU interface requires another explicit construction and
proof. No shared storage is silently copied between the two blocks.

## Kernel-checkable artifact

`emit-ripple-bit-lean.mjs` emits only the exact generated one-cell wiring,
initial template, entry labels and operand sites. It does not emit
expected arithmetic results or trace claims. The test re-generates this
file and requires byte-for-byte equality with the retained Lean module.
`RippleBit.lean` independently states the arithmetic/postcondition and
cost formula and uses the existing finite first-exit certificate checker.

* `PriorArt.RippleBit.checked`: all eight legal inputs accept the
  independently specified postcondition.
* `PriorArt.RippleBit.full_adder`: first positive exit at the stated
  exact step count with entire expected retained state.
* `PriorArt.RippleBit.exact_port_count`: actual step-by-step S/L count.
* `PriorArt.RippleBit.rejects_broken_carry`: a redirected carry-zero
  outlet to the failure terminal cannot satisfy the claim.

Fresh local Lean 4.24.0 build, warningAsError, of exact remote-pinned
`Common.lean` and `Certificate.lean` with the new generated and handwritten
modules. Standard axioms only (propext and Quot.sound for full_adder;
other new theorems have none). No sorry/admit or custom axiom. Integrated
full lake build remains the parent's integration obligation.

## Reproducibility

Place JS files under `research/vtech/lab` with the existing
`sl-network.mjs` and Gate 0 `one-barrel-net.mjs`, and place the two Lean
files under `prior-art`. Then from repository root:

```sh
node research/vtech/lab/emit-ripple-bit-lean.mjs | cmp - prior-art/RippleBitBlueprint.lean
node research/vtech/lab/test-ripple-alu.mjs
cd prior-art
lake env lean RippleBitBlueprint.lean -o RippleBitBlueprint.olean
LEAN_PATH=.:.lake/build/lib/lean lake env lean RippleBit.lean
```

The test can take an explicit path to the generated blueprint as its
first argument when run outside the repository. Native Lean source inputs
matched pinned repository blobs: Common `27e76b9fa4eb4765a772279c0ee06b644da5c428`;
Certificate `a328a37627f09359af83f3d1ac938282b560591f`.

Results: exhaustive all operands and both carry rails, widths 1–6
(10,920 cases), plus 2,000 width-8 repeated calls with retained B reused
without a data reset. 12,920 total ideal cases, 3,347,500 actual primitive
crossings. Conditional VTech-Net: 384 independently stepped cases, 92,640
actual calls, 621,914 executed room contacts + 26,566 final owed contacts
= 648,480 required contacts. Deliberately breaking a carry connection
between digits produces the wrong sum and fails the check. Neither
the upper nor lower route executor receives an arithmetic oracle.
