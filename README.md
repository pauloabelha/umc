# Universal Marble Computer

**A verified mathematical marble computer, with a separate mechanical qualification programme.**

**Start here:** [Canonical booklet laboratory](https://umc-rust.vercel.app/) · [Main booklet: Fixed-Wiring edition (PDF)](research/vtech/papers/umc-course/Universal-Marble-Computer-Fixed-Wiring.pdf) · [Course and sources](research/vtech/papers/umc-course/README.md) · [Viewer implementation and scope](research/vtech/lab/booklet/README.md) · [Marbly-8 computer observatory](https://umc-rust.vercel.app/research/vtech/lab/crystal.html). The viewer runs the current booklet’s direct and compiled circuits, including the six-switch register; it distinguishes semantic VTech-Net contacts from physics. Older manually preset routing demonstrations are historical experiments, not implementations of the current gates.

### Historical prototype: the marble return loop

Start with one marble and one loop. A powered Ferris wheel lifts the marble,
a ramp brings it down, and the same marble rolls back to the wheel. A machine
that can keep going starts there.

**[Run the marble loop](https://umc-rust.vercel.app/simulator/)** · [Research constitution](CONSTITUTION.md) · [Research notes](UMC.md)

[![The UMC simulator showing the Ferris-wheel lift and ramp of the marble return loop](docs/marble-loop.webp)](https://umc-rust.vercel.app/simulator/)

*The marble rounding the bend after the yellow ramp, in CPU physics mode.*

## Reading and verified-stack index

[Verified stack, manuscripts, proof registry and booklet](research/verified-stack/README.md). The registry distinguishes the Marble Rush FUN/Student editions, the living engineering booklet, and the independent abstract boundary papers. Stock-kit universality remains open.

[Research index and proof registry](docs/RESEARCH-INDEX.md) · [Mechanical bridge plan](docs/MECHANICAL-BRIDGE-PLAN.md) · [Student course](research/vtech/papers/umc-course/README.md) · [Proof statement review and non-vacuity witnesses](research/verified-stack/evidence/main-integration-2026-12-26/REVIEW.md).

[Minimal FUN universality audit](research/shared-toggle/universality/MINIMAL-AUDIT.md): independent direct compiler, exact terminal-state equivalence, and reproducible isolated Lean check.

[Carneiro / Mathlib independent universality bridge](carneiro/README.md): standard partial-recursive functions to the direct and fixed UMC barrel models; optional package, independent from the FUN proof.

## One marble, two proofs

**The ideal UMC is Turing universal.** In the first construction, the wiring
and starting port stay fixed. A finite inscription supplies a binary Turing
machine and its input. In the second, the machine determines the wiring of
each repeated tape cell. Both Lean proofs follow the marble through the
switches and establish when it halts and what it leaves on the tape.

[Illustrated paper (PDF)](research/shared-toggle/universality/UMC-Universality.pdf) ·
[Lean theorems and reproduction](research/shared-toggle/universality/README.md) ·
[Stock parts and the two-passage test](research/shared-toggle/STOCK.md)

The theorem requires extensible memory and a latch that two paths can flip.
A [second way to build that latch](research/shared-toggle/transverse/README.md)
uses one rocker. The arm records the old bit, and the marble's position
across that arm records the approach. Lean proves the construction for
separable lanes. A collision simulation using four staggered tracks passed
288 staged calls.

**[One Arm Is Enough](research/shared-toggle/one-arm/One-Arm.pdf)** shows
why only one arm needs to distinguish the feeds. Three levers implement
the shared switch. [Lean verifies both complete computations](research/shared-toggle/universality/OneArmNetwork.lean).
A [three-lever CPU test](research/shared-toggle/one-arm/README.md) passed
256 calls with a fixture repositioning the same marble between impacts.

**[After Left Comes Right](research/shared-toggle/relay/After-Left-Comes-Right.pdf)**
keeps the green lever's one entrance and two exits. On one path the
travelling marble flips the lever. On the other, a resident helper
flips it while the traveller waits. [Lean verifies the construction](research/shared-toggle/relay/README.md)
for ideal tipping barrels and material sorters, including batches of helpers.

**[Universal computation in a marble run](research/shared-toggle/one-barrel/Two-Meetings.pdf)**
develops a fixed interpreter whose program and input are encoded in
the initial settings of the levers. The [sixth edition](research/shared-toggle/one-barrel/Manuscript.md)
explains why the central difficulty is shared memory. Two instructions
can arrive on different tracks, but the single entrance to a lever
can erase that distinction just before the lever reports its value.
[The counter proof](research/shared-toggle/one-barrel/Counter.lean)
makes this difficulty precise for addition and subtraction. A second
kind of marble, material sorters and two meetings at a barrel provide
the operation needed for both the counter and the interpreter.
[The Lean proofs and proposed tests](research/shared-toggle/one-barrel/README.md)
specify the component laws on which the construction depends.

**Universality of stock Marble Rush remains open.**

## When may a marble stop?

A completed call can reset every switch and still hide a computation between visits. The [student guide](prior-art/student-label-cut-edition/STUDENT.pdf) begins with one bit. The [FUN manuscript](prior-art/fun-label-cut-edition/FUN.pdf) proves the directed label-cut equivalence and sharp bounds on the shortest failing history. A [separate paper](prior-art/short-call-edition/SHORT-CALLS.pdf) classifies networks of small switches by their local memory and visits per turn.

[Lean proofs and reproduction](prior-art/label-cut/README.md) · [Literature review](prior-art/label-cut/PRIOR-ART.md) · [Finite checks](prior-art/protection-experiments/README.md)

## What can a reset machine compute?

The [boundary paper](prior-art/changing-boundaries/BOUNDARIES.pdf) builds a two-entrance machine that restores its entire store on every completed call. Catching and relaunching the marble can run a binary tape program. The paper proves a bound on the number of intermediate states and shows why a common endpoint forces a visible cross when each state has at most one predecessor.

[Lean proofs](prior-art/changing-boundaries/README.md) · [Switch wiring and replay](prior-art/changing-boundaries/device/README.md) · [Finite strips](prior-art/changing-boundaries/SUCCINCT.md) · [Prior art](prior-art/changing-boundaries/PRIOR-ART.md)

## Computational power under changes of boundary

The [representation theorem paper](prior-art/boundary-spectrum/SPECTRUM.pdf) characterizes all effective safety spectra of deterministic two-visit full-reset transition systems. Empty exposure is trivial, singleton exposure supports arbitrary decidable languages, and a pair of exposed labels supports arbitrary co-recursively enumerable safety languages. The construction adds no public control labels.

[Lean and replay](prior-art/boundary-spectrum/README.md) · [Prior art](prior-art/boundary-spectrum/PRIOR-ART.md)

## Try the loop

1. Open [**Simple Loop**](https://umc-rust.vercel.app/simulator/?component=closed-loop&mode=cpu). Press **Run** and **Follow marble** to see the same marble return to the lift.
2. Open [**One-Bit Loop**](https://umc-rust.vercel.app/simulator/?component=toggle-loop&mode=cpu). Predict which way the same gate will tip on the next lap.
3. Open [**Two-Bit Carry**](https://umc-rust.vercel.app/simulator/?component=two-bit-carry&mode=cpu). Follow the carry from the low bit to the high bit in a single passage.

In CPU physics mode, contact, gravity, and the powered wheel move the marble.
The simulator observes where it goes. **Route model · no physics** is useful for
checking the intended path, but it does not tell you whether the geometry works.

## What's demonstrated

The public lab demonstrates circulation, one-bit memory, and a simulated
rigid-body two-bit carry in separate lessons. The public **closed Two-Bit Counter**
is still route-model only.

In a separate [CPU collision experiment](research/shared-toggle/counter-eight/README.md),
**one marble counted through two full cycles**. Each of the four starting
states worked at both 960 and 1920 Hz. All eight runs reached eight
increments, including seven unassisted trips back to the first gate.
Removing one return floor stopped every control before increment two.
This is a bounded simulation with estimated geometry. The fixture has
not been built or exposed as a public lesson.

Earlier versions explored logic gates, a half-adder, and a finite seven-instruction
INC/JUMP circuit. Those demos were withdrawn from the public lab. The
[historical audit](COMPONENT-AUDIT.md) preserves the earlier simulation checks,
including a [recorded 51-instruction trace](artifacts/machine-cpu-reference.json)
in the older four-bit model. That trace does not qualify the current geometry
or establish working register access. A physical instruction machine
remains open.

## Run locally

Node.js 20 or newer. The CPU lab needs no account, API key, or GPU.

```sh
git clone https://github.com/pauloabelha/umc.git
cd umc
npm ci
npm run dev:cpu
```

Open <http://127.0.0.1:5173/simulator/>. Run `npm test` for the Node test suite
and `npm run build` for the production bundle.

## Read the code

- [Public component catalog](src/simulator/catalog.js): what the lab exposes and
  which experiments are kept outside it.
- [Circuit composition](src/composition.js): how smaller parts combine into
  assemblies while keeping their own state.
- [Historical milestone](MILESTONE-STATUS.md) and [research references](references/README.md):
  the earlier machine design, its tests, and the ideas behind it.
