# Universal Marble Computer

Follow a marble from one rocker to a programmable computer.

**[Read the booklet · PDF](research/vtech/papers/umc-course/Universal-Marble-Computer-Fixed-Wiring.pdf)**　·　**[Open the virtual booklet](https://umc-rust.vercel.app/)**　·　**[Papers](papers/README.md)**

The [144-page *Fixed Wiring Edition*](https://umc-rust.vercel.app/book/Universal-Marble-Computer-Fixed-Wiring.pdf) opens with a program that writes `01010101…` on the [One-Bit Loop](https://umc-rust.vercel.app/research/vtech/lab/booklet/index.html?lesson=direct-loop). Each turn writes one digit. Inspect the [Bit](https://umc-rust.vercel.app/research/vtech/lab/booklet/index.html?lesson=direct-bit) to see what the loop remembers. In [Chapter 11](https://umc-rust.vercel.app/book/Universal-Marble-Computer-Fixed-Wiring.pdf#page=92), try to tell which of two hidden programs ran on the same track. The [web reading edition](https://umc-rust.vercel.app/book/) uses the identical prose and PDF diagrams, with all 29 live lesson destinations. All 29 lessons use the book’s [chapter map](research/vtech/lab/booklet/chapters.json).

In the [two-barrel Shared Bit](https://umc-rust.vercel.app/research/vtech/lab/booklet/index.html?lesson=direct-shared&layer=umc&returns=relay), follow both marbles and see why C can leave only after B flips the bit on a Blind request. Compare the [one-barrel version](https://umc-rust.vercel.app/research/vtech/lab/booklet/index.html?lesson=direct-shared&layer=umc&returns=shared&inside=1).

The program chapters follow **MarbleC → Marbly → UMC → VTech semantics → VTech physics**. Direct circuits start at their UMC wiring. Each physics view identifies its tested extent and any missing parts.

Open **Structure** in any lesson to explore the [recursive component library](research/vtech/lab/booklet/library/README.md). **Semantics** shows the transition table for the selected part. **Wiring optimization** explains the [one-wheel return](research/vtech/lab/booklet/compact/README.md) and the limits of sharing a path. The Bit lesson includes a construction plan with a colored unit cube for each level under each mounting point.

The [Component guide](COMPONENTS.md) follows one RF-bit request from the public ports through execution and inspection. It describes how to add a part, bind a model, and run a parallel search.

The [compositional mechanical contracts](src/mechanics/README.md) add geometry-independent transport and readiness models to the existing Components. The [first transport calibration coupons](research/vtech/lab/mechanics-calibration/README.md) and [RF height study](research/vtech/lab/booklet/rf-height-study/README.md) preserve successful and failed simulations; neither is stock-kit qualification.

## Papers

| Series | Read | Subject |
| --- | --- | --- |
| FUN | [Two Meetings at a Barrel](prior-art/marble-rush-fun-edition/FUN.pdf) | Universality and the seven-site construction |
| FUN Student | [A Student Guide](prior-art/marble-rush-student-expanded-edition/STUDENT.pdf) | A guided derivation of the same result |
| Stack | [Technical report](research/vtech/papers/umc-series/technical/UMC-Technical-Report-The-Verified-Stack.pdf) · [Student volume 1](research/vtech/papers/stack-student/vol-01/UMC-Stack-Student-Vol-01.pdf) | Programs, machines and verification |

## What's demonstrated

Lean proves universality for the ideal machine with extensible memory. The virtual booklet checks executions at the boundaries between models. A rigid-body simulation tests a candidate geometry. Stock-kit qualification still requires physical measurements and repeated builds.

[Constitution](CONSTITUTION.md) · [Proof registry](research/verified-stack/README.md) · [Booklet source, tests and physical evidence](research/vtech/lab/booklet/README.md) · [PDF source](research/vtech/papers/umc-course/README.md)

## Run locally

Use Node 24. Run `npm ci`, `npm test`, `npm run build` and `npm run preview`. Open [localhost:4173](http://localhost:4173/). With the preview running, use `UMC_URL=http://127.0.0.1:4173 npm run test:browser` to check the public lab and the 26 main lessons in Chromium. Run `UMC_URL=http://127.0.0.1:4173 npm run test:booklet:browser` for all 29 lessons including the three RF pages.

[Research archive](docs/RESEARCH-INDEX.md) · [Earlier experiments and simulator guide](https://github.com/pauloabelha/umc/blob/ddd8cb68195b850ca7cec14582a9f17c5da62732/README.md)
