# Pitt: Turing Tumble is Turing-Complete

**Primary source.** Lenny Pitt, *Turing Tumble is Turing-Complete*, Theoretical
Computer Science (2023), [DOI](https://doi.org/10.1016/j.tcs.2023.113734).
The local source used here is the 39-page [arXiv v1 preprint](https://arxiv.org/pdf/2110.09343v1)
(2021), preserved at [references/turing-tumble/pitt-turing-tumble.pdf](../references/turing-tumble/pitt-turing-tumble.pdf)
and [.txt](../references/turing-tumble/pitt-turing-tumble.txt). Page and section
numbers below refer to that preprint, not to the journal pagination.

## Native model, not UMC translated backwards

Turing Tumble uses a gravity-descending marble, reversible gear bits, ramps,
crossovers, interceptors and trigger/hopper pairs. A gear bit contacted by the
marble branches according to its old state and changes state. Other gear bits
on the same chain change with it. This is a shared state, not several variables
that an observer copies. A gear chain supplies an independent access site to
a shared bit at a different position. The ball itself does not carry any
programmable state beyond its route (and, in the three-hopper version, which
hopper launched it).

Pitt's §2.2 (pp. 9–10) uses a three-site gear assembly to make a non-destructive
read: first the marble branches and flips a bit, then it encounters the
restoration site on the selected path, flipping the chain again. A Write-0
or Write-1 encounters a second gear bit only if the old value equals the
desired value. The Ignore gadget is a read with merged exits. One must not
replace these actual visits by an ideal identity before checking their
contract. In particular, removing restoration demonstrably changes the state.

§3, Figures 1–2, organizes finite gear memory as a branching tree with common
gear rows, then writes in reverse order to avoid crossings among gear chains.
The general tree has 2^n−1 first-read gear sites and 2^n possible leaves for n
bits, before counting writes, gearing and passive transport. §4 instead uses
the one-hot finite control, so only n state paths are necessary per symbol.

§4, Figures 3–8, separates the finite control (STM and four-line router) from a
vertically repeated tape. Each three-cell has a head indicator h, symbol S,
and p, a gear alias of the previous cell's h. The p of the first cell is
not attached to a previous h. Two descending balls implement one successful
source transition: a query ball finds h=1 and reads S, then the 0- or 1-ball
passes through the appropriate STM tree, rewrites Q rows, selects L0/L1/R0/R1,
returns down the bus, clears h, writes S, and writes the neighboring h
(either by p or direct encounter). The next query begins through a hopper
trigger. If the head moves left from the first cell, source semantics are
undefined; the preprint offers interception to distinguish the crash from
normal halting.

The three-hopper version in §4 assumes arbitrarily many remote trigger
connections. §6 removes these by using a common c/r gear chain and polling.
The described timing separation assumes controlled periodic vertical descent.
The final version sketches a local query ladder replacing infinite gear
chains. It uses one additional descending ball per rung to relay the ready
bit and payload upward. The preprint explicitly leaves the complete
three-mode ladder construction and argument as an exercise (p. 37).
One trigger/hopper pair is not one circulating control marble.

## Checked Lean development

Lean 4.24.0; `Pitt.lean` is an original, independently checked reconstruction
of the preprint's ideal gear-row semantics. No theorem is imported as an axiom.

| Source claim | Lean declarations | Scope |
|---|---|---|
| §2.1: geared bit operation | `visit`, `visit_twice`, `visit_decodes_old` | Single ideal contact, shared bit. |
| §2.2: Read/Write/Ignore | `readTrace`, `writeTrace`, `read_contract`, `write_contract`, `ignore_contract`, `cut_restoration` | Two visits through shared state; physical placement not modeled. |
| §3: reverse writes | `destructiveScan`, `destructiveScan_branch`, `destructiveScan_frame`, `rewriteRows_at`, `rewriteRows_frame`, `destructive_rewrite_contract` | Actual old-state branching and row-local writes; one-hot §4 specialization rather than the complete exponential §3 tree. |
| §4: previous h alias | `previous_alias`, `clear_old_head`, `changeHead_contract` | Explicit shared marker writes and intermediate no-head state. |
| Lemma 5.1 | `destructive_rewrite_contract`, `oneHot_unique` | Exactly one active Q at completed checkpoints. |
| Lemma 5.2 | `changeHead_contract`, `oneHot_unique` | Exactly one active h after successful pair; boundary crash excluded. |
| Lemma 5.3 | `queryBall`, `computeBall`, `pair`, `queryBall_correct` | Pair models query then selected compute ball; full trigger scheduling not constructed. |
| Theorem 5.4 | `pair_correct`, `finite_prefix` | Induction on successful source transitions for a board prefix of adequate size. Explicit scan of Q and h; no independent stored state/head indices. |
| Corollaries 5.5–5.6, finite-prefix part | `pair_halts`, `pair_boundary_left`, `pair_capacity`, `sourcePath_extend`, `finite_capacity`, `every_finite_run` | Correct state/tape on all successful finite prefixes; normal source halt corresponds to interceptor outcome; invalid left move distinct from finite capacity. |
| §4 finite-control inscription | `compileTable`, `tableLookup_compile`, `compiled_pair_correct` | Finite list of two branches per row; explicit finite data replacing source callback in one checked pair. |
| §6, Figure 11 query ladder | `climb`, `climb_one`, `climb_top`, `ladder_delivery` | Payload travels from rung k to top after k climbing passes plus top receipt; retained ready marker remains unique during climbs. Does not prove complete polling and reset protocol. |

The abstract board uses Boolean functions for state-marker rows, head-marker
rows and symbol chains, with no independent numeric marker metadata. Finite
fuel bounds traversal; source configuration separately stores numeric state
and head. Query scans nondestructively; STM scans destructively, and later
reverse writes restore one-hot encoding. The compute bus scan followed by
clear/write is an equivalent checkpoint-level representation of the source's
combined Write-0/branch path: skipped zero h markers are unchanged, the selected
one is cleared, and no writes to unrelated tape memory occur. The proof does
not establish exact intermediate bus position or all rail visits.

The abstract source accepts a partial transition function. The preprint's
designation of a unique halt Qn with no outgoing entries is a specific
instance of this model. The finite-table theorem checks both entries of each
indexed row; matching the entire source run also requires all reached states
inside that fixed table. Sufficient cells are not supplied by an oracle:
`finite_capacity` proves finite bounds exist for every finite successful
prefix, and `sourcePath_extend` preserves such prefix relations when enlarging
capacity. It deliberately does not call those bounds computable before a
possibly nonterminating run.

## What remains open in this reconstruction

- Exact finite netlist expansion of every passive ramp, crossover, geared
  access site and interceptor in Figures 3–8, and the layout no-crossing proof
  (the preprint discusses it, but this Lean model does not certify it).
- Explicit trigger/hopper event timing and the §6 polling protocol; full
  installation of Figure 11 ladder into Figure 12 and its three-mode counter.
  The ladder theorem proves transfer only, and top receipt ends the modeled
  transfer; the reset-to-zero operation starting the next polling cycle is
  not yet encoded.
- A complete reduction from arbitrary Turing machines to the source
  conventions, and full halt/divergence equivalence in an unbounded physical
  event trace. The original paper states universality; this reconstruction
  checks the local simulation induction and finite-prefix adequacy, not the
  entire universality result at physical-part granularity.
- No collision simulation, manufactured gear chain, finite-build reliability,
  or asynchronous-race test has been carried out. One-hot markers here refer
  to ideal semantic state, not mechanically qualified parts.

## Comparison to UMC

The following prior-art features therefore cannot be claimed as new in UMC:
destructive read with restoration; state retention using linked access sites;
explicit tape head movement; a single finite control separate from replicated
memory; a simple uniform blank-cell background; reducing to a fixed universal
TM; extensible finite prefixes in principle; and a one-hopper computation
with the query-ladder sketch.

UMC's direct circuit, by contrast, uses a circulating control token rather than
launching a fresh marble for each query and compute phase. At the specified
ideal-model level UMC's S/L primitive differs from Turing Tumble's geared bit
access sites. Its local tape-cell compiler and its fixed stored-program
interpreter are different architectures; this alone says nothing about being
simpler or smaller. A defensible comparison must count geared access sites,
gears, ramps, crossovers, lifts, trigger links, generated balls, and completed
primitive visits under matched source machines and tape extents. It must also
distinguish ready checkpoints, lost/caught marbles, physical failure, boundary
failure, and capacity. No numeric resource superiority is inferred here.

## Reproduce

From the workspace containing Lean 4.24.0 on PATH:

```sh
lean Pitt.lean
```

The file includes `#print axioms` receipts for the principal theorem families.
The gear contracts depend on no axioms; the scan, finite-run, compilation,
and transfer theorems use only Lean's standard `propext` and `Quot.sound`.
