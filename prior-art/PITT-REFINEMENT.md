# Pitt: native step, return and finite supply

**Source:** Lenny Pitt, *Turing Tumble is Turing-Complete*,
[arXiv v1](https://arxiv.org/pdf/2110.09343v1) (2021), §§2.2, 4–5,
Figures 3–8. Journal publication 2023. See [PITT.md](PITT.md) for the prior
native gear-row development, source custody, and distinction between the
three-hopper construction and §6's polling/query-ladder variation.

The native proof is organized below in the same mathematical roles as the
Bickford progression, without replacing Pitt's mechanisms by Bickford's
double-switch ring or UMC's S/L switch. The important physical difference
is that computation in Pitt's §4 descends from a hopper and is intercepted.
The next ball is launched by a separate trigger. Control returns; the
same marble does not.

## 1. Initial encoding

The source configuration holds a natural-number control state, a natural-
number head position and a tape indexed from zero. The ideal TT board instead
has a one-hot family of STM Q rows, a one-hot family of tape-head h rows,
and retained tape-symbol S chains. In `encode` (Pitt.lean) each marker
family has exactly one set bit. The p gear alias of the previous h is
`previousMarker`; p of the first cell is unconnected. The finite transition
table is `compileTable`, containing two fixed output choices per state,
one for each hopper symbol. `tableLookup_compile` proves correspondence.
No target state contains a numeric head or parallel numeric control-state
register.

`start` (PittRefinement.lean) adds the ready-query port and explicitly
declared unlimited hopper supply. Native finite runs can instead start
with a precharged `Cycle.Supply.reservoir`. Credits count individual
marble releases, not joules, time or lifts.

## 2. Local read

`visit` branches by the old gear bit and flips its chain.
`read_contract` is proved from two gear contacts, not assumed
nondestructive functionality. A query ball uses this gadget while scanning
h and then S: `queryBall_correct`. The resulting symbol is a route-trigger
label (0/1 hopper selection), not data copied into an invisible controller.
`query_release` opens the Q hopper only with one credit;
`query_intercept` exposes the selected next trigger after the descending
query phase.

## 3. Conditional write

The computing ball traverses the selected STM tree destructively:
`destructiveScan_branch`. It writes each Q row in reverse order:
`destructive_rewrite_contract`. It leaves on one of four L0/L1/R0/R1
paths. Whereas the query bus reads h nondestructively, the action bus
uses a Write-0 that leaves the bus only when the OLD h was 1.
The new `actionBus` executes those Write-0 operations, and
`actionBus_oneHot`/`actionBus_head` prove it reaches the active marker
and leaves every marker zero. The selected S uses the same local write
gadget. For a left move, `neighborWrites` writes the predecessor h
through p; for right movement it writes p=0 then the next h=1.
`neighbor_empty` proves either legal choice restores exactly one marker.

`busCompute` implements this finer action-line behavior; its equality
with the earlier native checkpoint model is `bus_refines_native`.
The actual trigger-phase executor calls `busCompute`, not the independent
source transition function. The native `compiled_pair_correct` theorem
connects the finite inscription and completed board to the source step.

## 4. Preserve context

`setBit_elsewhere`, `rewriteRows_frame` and `destructiveScan_frame`
show exactly which retained degrees of freedom remain untouched by
local writes. `tape_write_correspondence` identifies the resulting tape
with the source write at the old head alone. `write_same` means skipped
zero markers stay zero despite being visited and written by the bus;
it is used in the action-bus proof. State identity and symbol are carried
respectively by Q rows and selected query/compute path, not reconstructed
from the source configuration.

The boundary-failure observer deliberately does not roll back the writes:
`faultBoard` and `fault_effects` recover the already-written Q and S
and an all-zero h family. For p of the first cell, the unconnected
dummy gear is not part of the modeled h family. These are ideal retained
state effects, not instantaneous mechanical contact snapshots.

## 5. Completed machine step

A complete §4 transaction is now a positive, finite native trace with an
explicit first next checkpoint. Its five ordered protocol crossings are:

| Before | Event | After | Credit |
|---|---|---|---:|
| readyQuery | Q hopper release | queryBelow | 1 |
| queryBelow | read h and S, intercept, request 0/1 | requestCompute | 0 |
| requestCompute | selected hopper release | computeBelow | 1 |
| computeBelow | STM/router/bus/local writes, intercept | requestQuery | 0 |
| requestQuery | next Q readiness | readyQuery | 0 |

`pair_first_exit` proves this exact five-phase trace, including absence
of any intermediate ready checkpoint. Every phase invokes its native
proof: `query_release`, `query_intercept`, `compute_release`,
`compute_intercept`, `query_return`.

**These are five protocol crossings, not five gear contacts.** One bus
scan may traverse arbitrarily many cells; one STM pass may traverse
many state rows. Primitive shared gear contact semantics are in Pitt.lean,
but the full geometric sequence of ramps, crossovers, Ignore contacts and
trigger connector motions is not represented here. There is no legitimate
ratio between these phase counts and another model's primitive contact
counts.

## 6. Finite prefix induction

`finite_reservoir_replay` takes the native successful `SourcePath`.
For n source transitions it constructs exactly 5n protocol crossings,
consuming exactly 2n precharged marble credits and leaving any unused
credits intact. It yields the encoded final source configuration, not
merely a matching output bit. `finite_prefix_extend` proves increasing
the finite STM and/or the tape prefix retains this complete successful
prefix. This builds on the native `finite_capacity` theorem establishing
finite bounds for every successful finite source path. No claim is made
that the minimum resources can be predicted for arbitrary diverging
computations.

## 7. Halt and capacity

If the STM row corresponds to its designated halt, the computing ball
is intercepted. `compute_halt` keeps the changed Q rows from their
destructive read, and puts the old Q identity in the actual terminal exit.
The observed output uses h and S; it does not rewrite Q rows to pretend
the halt was a successful transition. `halt_first_exit` proves four
phase crossings and two releases from the ready checkpoint to this
terminal route. `finite_prefix_halts` composes a successful prefix with
this extra detection pair: n successful source transitions plus halt
detection use 5n+4 protocol phases and 2n+2 marble credits.

Finite capacity, an illegal move off the left end, absent marker and
insufficient supply are distinct tagged outcomes. Neither is a normal
halt with an output. The fault state records the partial writes as
above. `empty_query` and `empty_compute` demonstrate both depletion
points. On the source's unbounded tape, a missing final capacity is
excluded by the sufficient-prefix hypothesis, not reclassified as halt.

## 8. Control-return supply and executable witnesses

The first source example of §4 (erase unary input) is instantiated by
`eraseUnary`, `unaryOne`, with an explicit 3-state table and a one-symbol
input. The following end-to-end certificates reduce by `rfl`, without
any axioms:

- `unaryOne_halt`: four source transitions, then the terminal query/compute
  pair, with all 24 crossings and ten supplied balls. Final tape blank,
  head back at cell 1, terminal route state 2, and exhausted credit count.
- `unaryOne_no_extra_ball`: one more crossing is impossible after halt.
- `unaryOne_exhausted`: nine credits run out at the last compute release;
  no new ball appears and no terminal exit is produced.
- `unaryOne_capacity`: the first right update exceeds a two-cell board;
  capacity differs from halt, tape writes are retained, and no head marker
  remains.

The three-hopper/remote-trigger assumption belongs to the §4 construction.
A physical implementation of the long trigger connectors, timing of
interception/release ordering, and sufficient supplies remains unqualified.
Pitt's §6 single-hopper polling and local query ladder are distinct, and
the previously proved `ladder_delivery` transfer alone cannot be silently
substituted for them. The complete three-mode counter/layer integration
and polling race proof are not yet in Lean.

## 9. Common refinement adapter, after native proof

The native proof above precedes the adapter. A direct instance of
`Schema.Refinement` for *all* source configurations would be incorrect:
its `source = none` clause covers both halt and illegal left move, and an
arbitrary finite tape cannot implement every future source move.

We instead define `Safe` and `Domain`: all reachable configurations stay
within the designated finite state table and tape prefix, and legal
instructions have valid neighbors. The proof of this property is separate
from the executor and not consulted during a transition. `readout` is a
noncomputable specification: it reads the terminal route, scans the h
marker, takes the literal symbol chains, then checks membership of this
proof domain. The safe predicate is not claimed decidable on arbitrary
configurations.

`safeRefinement` discharges every common schema obligation on that
restricted domain with `pair_first_exit`, `halt_first_exit` and the actual
terminal observation. `safe_halt_iff` then establishes halt/output
equivalence in both directions for this domain under explicitly unlimited
ideal hopper supply. Finite-supply results above are separately established
rather than hidden in the common schema. This adapter is not an
unbounded physical TT universality theorem.

## Verification

```sh
cd prior-art
lake build
lake env lean -DwarningAsError=true PittRefinement.lean
```

The direct Lean 4.24.0 check exits successfully with zero warnings.
Principal theorem audit is in the file: standard `propext`,
`Classical.choice` and `Quot.sound` only; the concrete example certificates
have no axioms. No placeholders or custom axioms. The repo's shared lakefile
can list this module alongside the Bickford and Ani development once
integrated. No physical collision evidence is claimed.
