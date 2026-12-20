# Universal Marble Computer

**A browser-based physics lab for building a computer out of marble-run parts.**

Start with one marble and one loop. A powered Ferris wheel lifts the marble,
a ramp brings it down, and the same marble rolls back to the wheel. A machine
that can keep going starts there.

**[Run the marble loop](https://umc-rust.vercel.app/simulator/)** · [Research constitution](CONSTITUTION.md) · [Research notes](UMC.md)

[![The UMC simulator showing the Ferris-wheel lift and ramp of the marble return loop](docs/marble-loop.webp)](https://umc-rust.vercel.app/simulator/)

*The marble rounding the bend after the yellow ramp, in CPU physics mode.*

## Try the loop

1. Select **Ferris wheel · ramp circuit** and leave execution in **Physical · CPU**.
2. Press **Run**, then **Follow marble** to see the pickup, lift, and return.
3. Try the T-gate separately to see the lever toggle as the marble passes. The
   toggle alone does not demonstrate a register read or write.

In CPU physics mode, contact, gravity, and the powered wheel move the marble.
The simulator observes where it goes. **Route model · no physics** is useful for
checking the intended path, but it does not tell you whether the geometry works.

## What's demonstrated

The current public lab covers individual parts and the basic return loop. The
geometry and materials are approximate; this is a simulation, not a built
machine or a fit test for stock toy parts.

Earlier versions explored logic gates, a half-adder, and a finite seven-instruction
INC/JUMP circuit. Those demos were withdrawn from the public lab. The
[historical audit](COMPONENT-AUDIT.md) preserves the earlier simulation checks,
including a [recorded 51-instruction trace](artifacts/machine-cpu-reference.json)
in the older four-bit model. That trace does not qualify the current geometry
or establish working register access. A physical instruction machine and
universality remain open.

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
