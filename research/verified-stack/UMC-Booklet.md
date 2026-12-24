---
title: "The Universal Marble Computer"
subtitle: "From a bit to a program — a guide to the verified stack"
author: "UMC research programme"
date: "24 December 2026 · Living engineering booklet 0.1"
documentclass: article
fontsize: 11pt
geometry: margin=0.85in
colorlinks: true
linkcolor: teal
urlcolor: teal
header-includes:
 - \usepackage{fontspec}
 - \usepackage{xcolor}
 - \usepackage{fancyhdr}
 - \usepackage{titlesec}
 - \definecolor{cypress}{HTML}{315E54}
 - \definecolor{earth}{HTML}{A46D3C}
 - \titleformat{\section}{\Large\bfseries\color{cypress}}{\thesection}{0.6em}{}
 - \titleformat{\subsection}{\large\bfseries\color{cypress}}{\thesubsection}{0.6em}{}
 - \pagestyle{fancy}
 - \fancyhf{}
 - \fancyhead[L]{\small\color{cypress}UMC / The verified stack}
 - \fancyhead[R]{\small Living booklet}
 - \fancyfoot[C]{\small\thepage}
 - \setlength{\headheight}{15pt}
---

## What are we building?

A computer whose computations can be followed all the way down to a marble crossing a particular piece of plastic. We want to write a program, see the program become instructions, see the instructions become traversals, and watch the underlying physical assembly execute them. The machine, proof and explanation should describe the same object.

There are three kinds of evidence in this project. An **ideal mathematical proof** establishes facts about local transition rules. A **collision experiment** tests a particular modeled mechanism. A **physical qualification** establishes that real parts, tolerances and handoffs satisfy their contracts. They must never be conflated.

The ideal UMC already has a proof of Turing universality, including a fixed interpreter with extensible memory. The Marble Rush-inspired shared-switch construction has conditional mathematical proofs. An unmodified stock VTech universal computer has **not** been demonstrated. The current tic-tac-toe game runs on a real ideal shared-switch network, not a fitted stock kit.

This booklet explains how to turn those achievements into a complete computer. The scientific proof is developed independently in [Universal Computation in a Marble Run: Two Meetings at a Barrel](https://github.com/pauloabelha/umc/tree/research/directed-gizmos/prior-art/marble-rush-fun-edition) (FUN draft). The [expanded student edition](https://github.com/pauloabelha/umc/tree/research/directed-gizmos/prior-art/marble-rush-student-expanded-edition) walks through its mathematics slowly. This booklet is the engineering and conceptual guide, rather than a third copy of the paper.

**First application:** tic-tac-toe across every honest layer.  
**Long-term target:** GPT-2 inference, after verified numerical kernels and a small transformer.  
**Rule:** no hidden operation and no invented physical circuit.

\newpage

## 1. A marble is not the bit

A retained lever has two stable orientations. Call them 0 and 1. The lever stores the bit. The travelling marble is a *control token*: its location identifies which operation is taking place.

The ideal shared-switch component has two entrances and three exits. On the sense entrance S the old bit chooses one of two exits and the bit flips. On the line entrance T (called L in the code), the bit flips but the marble takes the independent line exit.

| Entrance | Old bit | Outlet | New bit |
|:---|---:|:---|---:|
| S | 0 | 0 | 1 |
| S | 1 | 1 | 0 |
| T | 0 | line | 1 |
| T | 1 | line | 0 |

This table is our *primitive operational semantics*. It is not yet a specification of how the plastic must be molded. In real hardware we must construct a mechanism that satisfies every row, including reuse.

A simple ripple increment connects the old-one output of each low bit to the next bit. The old-zero outlet completes the increment; reaching the high-bit one outlet signals overflow. Notice that an input word 0111 may temporarily look like 0110, 0100, then 0000 before the final 1000.

The intermediate value is perfectly legitimate. The operation is not complete until the marble reaches its prescribed exit. This distinction anticipates instruction retirement in a processor.

The loop requires a physically available return path and energy to restore height. The semantic loop is not sufficient evidence of a working lift. A successful physical run must arrive at the actual entrance again, without the simulator teleporting the marble.

\newpage

## 2. Three structures, one machine

A **Component definition** describes a reusable behavior with typed ports and retained state. A **Component instance** has its own identity, state, and physical placement when a realization exists. A composite Component contains instances of smaller Components; a leaf is an elementary part in the selected vocabulary.

```
Counter
  bit 0 : SharedSwitch
  bit 1 : SharedSwitch
  return : Transport
```

That tree describes ownership, not the route of execution. Wires connect ports. Feedback edges can create cycles. The state of one instance must never be copied merely because it is reached twice.

![Containment and the executed trace differ.](figures/trace.svg)

In electronic design the analogous artifact is the *hierarchical netlist*. Elaboration instantiates a parameterized design, and flattening exposes its elementary instances and their wiring. Yosys supplies a useful precedent for [hierarchy and flattening](https://yosyshq.readthedocs.io/projects/yosys/en/v0.60/cmd/index_passes_hierarchy.html).

The runtime configuration consists of the token cursor, retained leaf state, any pending traversal, and the relevant semantic or physical clock. A *small step* is a local crossing and its fixed outgoing connection. A *big step* is a completed traversal of a composite. The latter is derived from the former.

For a composite C, write its contract as

$$
\mathrm{Traverse}(C,i,s)\Downarrow(o,s',\tau,d).
$$

Here $i,o$ are boundary ports, $s,s'$ the retained state, $\tau$ the actual leaf-event sequence, and $d$ a specified cost or duration measure. The first external exit defines completion. Blocking, divergence, overflow and halting are different outcomes.

The component tree is static; the **traversal tree** is an ordered dynamic receipt. One leaf identity can appear many times in its execution. The proof question is whether expanding the dynamic receipt gives the exact flat execution trace. This is compositional operational semantics, in the tradition of [Plotkin](https://homepages.inf.ed.ac.uk/gdp/publications/sos_jlap.pdf).

\newpage

## 3. The six-layer stack and its observer

| Layer | Name | Role |
|:---|:---|:---|
| 5 | MarbleC | Source language and compiler |
| 4 | Marbly | Instruction set architecture, program words |
| 3 | MarbleCore | Parameterized hardware blocks and macro contracts |
| 2 | UMC-IR | Ideal shared-switch hardware IR, narrow waist |
| 1 | VTech-Net | Logical asynchronous room/part netlist |
| 0 | VTech-Geom | Spatial placement and routing |
| +1 | UMC-View | Read-only rendering/debugging plane |

![The six-layer stack and observer (architectural diagram).](figures/stack.svg)

Each arrow has its own simulation theorem. Above the waist, the ideal sequential machine refines the source observation contract. Below the waist, asynchronous helper returns may be silent in the observable trace, but the correctness proof must include their possible schedules. One cannot require literal microstep equality between machine languages with different granularity.

The *narrow waist* is an ideal shared-switch graph. Marbly is the ISA, not the graph itself. Software compilation and hardware compilation are different operations.

The current MarbleC compiler is a bounded C-like language with bits, small words, conditions and loops. Marbly currently has four operations: TGL, TEST, JMP and HALT. The game uses a fixed bit-programmed machine with 32 data bits and 128 ROM words. Neither a 32-bit load/store RISC ISA nor a C99 compiler has yet been implemented.

The future MarbleCore library should include registers, arithmetic and random-access memory. Each macro has a verified blueprint and a mathematical contract. A macro is not permitted to become a hidden computational oracle.

[CompCert](https://compcert.org/man/manual001.html) is the model for compiler semantic preservation; [Abadi and Lamport](https://www.microsoft.com/en-us/research/publication/the-existence-of-refinement-mappings/) provide the appropriate refinement language. A refined implementation may take multiple lower-level steps before its next architectural observation.

\newpage

## 4. The actual game and the receipt checker

The current tic-tac-toe program is authored in MarbleC and compiled to 128 Marbly words. It executes on a fixed 165,760-site switch network. The UI sets four input latches at a stopped boundary; the network performs placement, occupied-square rejection, win/draw determination and turn update. The board display reads retained bits only after completion.

The emitted ROM was independently decoded and tested on 81,360 full boundary words: all reachable nonterminal boards, nine admissible squares and two starting error-flag values. Five long cases also ran on the literal primitive simulator. Across multiple playback modes, the independent browser oracle checked every crossing of a fixed eight-move fixture. Those are scoped tests, not a general compiler correctness theorem.

Source maps connect Marbly instructions to MarbleC source spans. Optimization may merge several source locations into one instruction, so a debugger must preserve all possible origins. At an in-flight pause, it displays the last completed architectural boundary *and* the actual current microstate. It does not pretend the intermediate bits are a retired source operation.

A new Lean checker recomputes the event record from the existing local transition table:

```
site, entrance, old state, selected outlet,
new state, next destination
```

It checks every event, rather than accepting the next destination from an untrusted receipt. Recursive call nodes refer to actual scopes in a finite ownership tree. The checker establishes first exit of each scope, not just the final answer. Nesting must descend strictly in the static tree; sequential calls may revisit the same instance.

The positive two-bit ripple cases and deliberately cut carry have been checked by Lean kernel reduction. The full hierarchical wiring elaborator remains to be built. Read the [Phase 1 proof](https://github.com/pauloabelha/umc/tree/research/directed-gizmos/prior-art) under HierarchicalReceipt and ScopedHierarchy, alongside the existing Certificate and Common modules.

\newpage

## 5. From a logical room to real tracks

The FUN paper tackles the missing primitive: how one retained bit can be shared by two distinct entrances even though a stock-style lever has one entrance. It uses two meetings at a barrel, a resident helper, material sorters and independent phase levers.

The ideal room proof is conditional on component laws. In its specified direct-read architecture it establishes a restricted minimum of seven sites. It does not establish global minimality across all imaginable mechanical mechanisms. Existing marble, train and switching-gadget precedents are explicitly credited.

The mathematical VTech-Net layer represents a topological asynchronous room network. If the control has completed a call but a helper is still returning, the observable retained bit and next port may still be well defined. The lower-level state includes that pending return. The one-barrel proof identifies admissible checkpoint states and proves refinement for the modeled schedules. Two states with the same logical bit need not have identical microscopic helper positions.

Actual stock implementation is a separate engineering task. First, technology mapping substitutes an assembly of real part types for each ideal operation. Placement assigns their poses and occupied lattice cells. Routing connects actual compatible ports and realizes gradients, clearances, transport and energy return. This is analogous to [technology mapping in EDA](https://yosyshq.net/yosys/files/yosys_manual.pdf#page=68).

A design rule check verifies spatial conditions, not reliable collision dynamics. That requires further evidence: repeated contact sequences, correct material routing, no intervention, tolerance and reset tests. The tested stock M-56 far handoff and M-18 mixed release/reset remain unqualified. A VTech compiler must reject unresolved mappings rather than fill gaps with fictitious plastic.

\newpage

## 6. The one-pane microscope

The user interface is a pure observer and boundary-input controller. Every view is a projection of one authoritative execution snapshot. The hierarchy is not five independent applications computing five versions of a result.

| View | What it may read |
|:---|:---|
| Game | Completed architectural output bits |
| Source | Proven source origin(s), last completed state |
| Marbly | Current PC, pending or retired instruction |
| UMC-IR | Actual leaf identity, local state, input/outlet, route cell |
| VTech-Net | Concrete logical room and admissible helper state |
| VTech-Geom | Actual placed part, continuous pose and contact observations |

The native lesson top view projects the same modeled bodies supplied to the 3D renderer. The compiled game's current route projection is a conditional integer-cell centreline, not an unmodified VTech build. Its indexed switch memory raster is useful as memory inspection, but is not a spatial top view.

A cell can belong to a rail, a merger, a switch, or a part of a composite footprint. A switch may occupy many cells. The mapping is not one cell per switch. The viewer must preserve actual part/route identity and distinguish semantic lattice position, port-only reference and measured physical position.

Playback speed changes scheduling and rendering, never the transition rules. The existing watch mode waits for each pending route to finish before issuing the next crossing. Faster modes process every crossing but render sampled frames. A future accelerator may display aggregated counts only if derived from checked contracts. It cannot invent glowing traffic from a guessed route.

The [live workshop](https://umc-36c6tmsi0-pauloabelhas-projects.vercel.app/) offers the component ladder and the semantic game. Its VTech mode explicitly discloses that the full game assembly does not exist yet.

\newpage

## 7. From small machine to GPT-2

The target order matters. We must first close the complete tic-tac-toe vertical slice. Then build reusable numerical components: bitwise operations, bounded addition/subtraction, addressing, read/write and return. Only then pursue a larger ISA and efficient RAM.

TreeRAM is a promising candidate, not an established construction. Binary addressing suggests logarithmic depth; a real implementation must prove address transport, data access, return, state restoration and resource counts. A 4 MiB memory contains 33,554,432 bits before switch replication or routing. Logarithmic access does not mean logarithmic physical storage.

A dual-face block has a blueprint (elaboratable implementation) and a macro specification. An **Honesty Theorem** must relate the macro operation to the actual completed blueprint traversal and its cost. If helper state survives at checkpoints, the accelerator must store it, or prove that a canonical representative suffices for subsequent observations. Exact contact counts do not automatically imply exact lift cycles, joules or real time.

A tiny transformer should be the first numerical application after tic-tac-toe and basic kernels. The GPT-2 goal is inference on a specified pinned model, including explicit weights, tokenizer/memory interface, arithmetic format, activation and normalization algorithms, and comparison to a reference implementation. Quantized inference is a separately specified numerical program; we must measure the deviation from the original model. An accelerated inference path may summarize only verified operations, not delegate matrix multiplication to unrelated native code while displaying marble animations.

Parallel cores are a later architecture. A barrier protocol, buffer ownership handoff and cross-core communication need proved safety, progress and deterministic observation. Bulk synchronous parallelism is a useful design discipline, not a free proof of metastability avoidance or atomicity.

\newpage

## 8. The papers and the proof library

The research corpus has three principal reading paths:

- **FUN paper:** [Universal Computation in a Marble Run: Two Meetings at a Barrel](https://github.com/pauloabelha/umc/tree/research/directed-gizmos/prior-art/marble-rush-fun-edition). Narrow mathematical contribution and related work.
- **FUN Student:** [Expanded reading edition](https://github.com/pauloabelha/umc/tree/research/directed-gizmos/prior-art/marble-rush-student-expanded-edition). Carefully teaches the mathematical proof.
- **This booklet:** software-to-mechanics architecture and progress. Does not replace the theorem or proof.

Earlier abstract results deserve their own manuscripts:

- [When May a Marble Stop?](https://github.com/pauloabelha/umc/tree/2f4d19b9d8f7de0ae236949ccd9462225a02a00f/prior-art/fun-label-cut-edition): entrance protection and directed label cut.
- [How Much Can Two Visits Compute?](https://github.com/pauloabelha/umc/tree/2f4d19b9d8f7de0ae236949ccd9462225a02a00f/prior-art/short-call-edition): complexity of short-call networks.
- [What Can a Reset Machine Compute?](https://github.com/pauloabelha/umc/tree/2f4d19b9d8f7de0ae236949ccd9462225a02a00f/prior-art/changing-boundaries): reset and boundary observation.
- [Computational Power under Changes of Boundary](https://github.com/pauloabelha/umc/tree/2f4d19b9d8f7de0ae236949ccd9462225a02a00f/prior-art/boundary-spectrum): effective safety spectra and alternation.

The [verified stack registry](https://github.com/pauloabelha/umc/tree/research/directed-gizmos/research/verified-stack) indexes these documents and the exact proof libraries, separate code branch and evidence. Frozen manuscripts stay linked to their own source versions. In-progress research must never be silently represented as a completed theorem.

**The next experiment:** finish the typed hierarchical wiring schema and elaboration theorem, then certify its translation into the conditional logical VTech room network. Connect a small real counter to the common trace observer. Qualify the stock mechanism and place the smallest physical circuit before scaling. Every higher layer should then be a client of that verified interface.

The ultimate deliverable is not an animation: it is a computer whose explanation survives arbitrarily deep inspection.
