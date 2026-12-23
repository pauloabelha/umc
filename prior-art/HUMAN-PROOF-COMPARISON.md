# How the two human constructions prove computation

Working comparison before introducing UMC as a third case. The original
author accounts govern the claim, and the new Lean code checks explicitly
identified reconstructions. Similar names alone are not evidence of similar
proofs.

## Source and scope

Neil Bickford, [Marble Runs and Turing Machines (G4G11, 2014)](https://nbickford.wordpress.com/2014/03/25/images-from-marble-runs-and-turing-machines/):
the author's illustrated account describes the single-marble double-switch
construction, scalable shared switch, caller mechanism, and a bounded
Turing-machine reduction. The full original netlist and slide proof have
not been recovered. We cannot attribute a uniform unbounded-tape result
to this source.

Lenny Pitt, [Turing Tumble is Turing-Complete](https://arxiv.org/abs/2110.09343)
(2021 preprint, 2023 journal article): the original text specifies reusable
gadgets (§2), a finite-control simulator and repeating tape (§§3–4), proves
invariants and simulation (Lemmas 5.1–5.3, Theorem 5.4), and develops a
single-hopper alternative (§6). The final integrated polling construction
is an exercise for the reader, not a checked netlist in the paper.

## Proof A: the Bickford construction, on its own terms

**Primitive.** A double switch couples two entrances to a single retained
bit. Entering either branches on the old value and complements it.

**First mechanism.** A ring of stations represents one logical bit using
several agreeing local copies. A traversal visits and flips each copy, marks
each station, detects its original station on the return, and traverses the
ring once more to clear the marks. A final nondestructive read gives the new
logical bit. The proof uses two separate passes and their local invariants,
not a postulated operation changing all copies simultaneously.

**Second mechanism.** To preserve the requesting entrance through shared
work, the author records it and later searches for it. The return route
encodes both the original input and the result. This permits the caller to
continue even though the marble passed through an intervening common route.

**Third mechanism.** The author assembles tape-cell operations and a
programmed network into a finite tape-machine simulation. The source
supports the architectural claim; the exact full circuit reduction has
not yet been independently reconstructed. Do not insert an oracle for
a tape-cell read or a state-dependent external router.

Checked reconstruction: `Bickford.cross_twice`, `readReturn_correct`,
`write_pass`, `erase_pass`, `nSwitch`, `nSwitch_beforeExit`,
`callerSearch`. The native proof is in [Bickford.lean](Bickford.lean). See
[BICKFORD.md](BICKFORD.md) for reconstruction choices and limits.

## Proof B: the Pitt construction, on its own terms

**Primitive.** A geared bit changes shared mechanical state whenever a
marble passes through any coupled gear bit. A traversal reveals the old
value. The physical gear chain is one logical degree of freedom even
though it contains multiple entrances.

**First mechanism.** A nondestructive read uses a second encounter on the
chosen branch to restore the state. To write a specified bit, a second
encounter is used only if the first encounter changed a value that was
already correct. Other lanes can cross the geared structure without
changing its state by using the same restoration.

**Second mechanism.** A query marble searches for the unique active head
marker, reads the scanned symbol, and triggers the corresponding computing
marble. The computing marble uses the unique finite-control marker to
enter the correct fixed instruction path, updates the symbol and state,
and moves the head marker through a local neighboring connection. The
next trigger initiates another query. This is a feedback cycle even though
the same material carrier does not travel upward.

**Third mechanism.** The native proof is an induction on successive
query/computation pairs. Lemma 5.1 establishes the finite-control invariant;
Lemma 5.2 establishes the head invariant, with the specified left boundary
exception; Lemma 5.3 establishes the alternating carrier protocol.
Theorem 5.4 follows by proving each pair implements one source transition
at the observation boundary. A repeating blank-cell structure provides
unbounded ideal memory, while a finite physical board can exhaust its
capacity.

Checked reconstruction: `Pitt.read_contract`, `write_contract`,
`scan_oneHot`, `rewriteRows_contract`, `changeHead_contract`,
`pair_correct`, `pair_halts`, `finite_prefix`, `every_finite_run`,
`ladder_delivery`. See [PITT.md](PITT.md) for exactly what is verified
and what still depends on the explicit integrated trigger/polling protocol.

## What can be aligned without changing the proofs?

| Proof obligation | Bickford | Pitt |
| --- | --- | --- |
| Local destructive visit | One of two mouths toggles shared bit | Geared entrance toggles shared chain |
| Shared logical state | Cyclic agreement of physical copies, restored at completion | Mechanical aliasing among linked sites |
| Read without mutation | Two visits to storage, helper restores route | Branch then second geared encounter |
| Preserve continuation | Mark caller and search after common route | Query result chooses the next released marble |
| State invariant | Copies agree; auxiliary marks clear at boundary | One active control row; one active head row |
| Repeat operation | One marble returns through fixed circuit | Alternating trigger/release protocol |
| Inductive global step | Finite tape machine, exact reduction still open | Pair simulation, explicit native lemmas |
| Space extension | Not recovered in original source | Uniform blank repeating region |
| Supply | Restore marble to appropriate height | Resupply elevated marbles |

The first productive abstraction is not an identical component inventory.
It is the idea of a **transaction on shared retained state with a named
continuation and a ready invariant**. A claim about a completed transaction
must be justified by the local traversal and must say what it leaves
unchanged. Some mechanisms realize aliasing through synchronized copies;
others share a physical degree of freedom. That difference is meaningful
and must not be erased.

## How to converge

Keep the native files authoritative. In the next layer, prove equivalent
contracts in the same order, with a local transition function and its frame
conditions. Replace finite gadgets by verified concrete JSON descriptions
when that correspondence is proved. Use the same induction principles only
once they apply to both actual executions. Distinguish finite reachability,
uniform extension and exact halt/output; a genuine bounded proof cannot
be converted to unbounded universality by renaming it.

The shared checker in `Certificate.lean` tests finite concrete claims, and
the candidate `Schema.Refinement` proves a general exact halt/output theorem
conditional on its premises. Neither relieves us of the obligation to prove
the complete native construction. When the equivalences are earned,
bring UMC in as a third independent realization and test whether its
existing proof supplies the same objects without adding special cases.

## The comparison now has a checked commuting diagram

The new native developments are
[BickfordRefinement.lean](BickfordRefinement.lean),
[BickfordSchema.lean](BickfordSchema.lean) and
[PittRefinement.lean](PittRefinement.lean). Their proof narratives use the
same sequence of questions without treating their transitions as equal.
Bickford's completed cell macro has an actual primitive-level proof,
including explicit wire events and bidirectional halt/capacity observation.
Pitt's two-ball query/compute phases have explicit supply, output decoding,
failure, finite-prefix extension, and finite-safe halt reflection.

The key alignment is [CompareSources.lean](CompareSources.lean).
`left_commutes` and `right_commutes` show the two source models agree
on an ordinary interior transition under the same table and the same
tape (extended by zero outside the finite Bickford tape).
`prefix_native` turns the Bickford finite source run into Pitt's native
inductive path. The theorem `two_carriers_same_prefix` lifts this
common source run into **both** native target executions: a primitive
Bickford crossing/wire trace and a Pitt hopper-protocol phase trace.
The source input, the final running configuration, and all tape data
agree. The numerical step units are deliberately distinct.

The two native halt conventions need care. In Bickford's reconstruction
the final cell executes a halt transaction, and the existing output port
preserves the head and tape but does not identify the preceding control
state. Pitt detects an absent rule and retains the terminal state as a
route label. `halt_tape` proves unchanged-tape agreement when the
Bickford halt rule is compiled to restore its original bit. We will not
recover a lost state from an assumed hidden register; either expose a
state-indexed halt route or use a common projected output.

This is why the [Observable](Observable.lean) interface is relational.
A native ready state need not be canonical (Bickford can return to the
same ring with a different cursor representation). Typed observations
express distinctions that actually survive at the output. The proved
`observation_iff` factors a target trace at its first exits; the
abstract theorem is sound with a separately proved transition relation
and terminal observation, not with an assumed canonical reset.

The generic unbounded memory extension remains a separate obligation.
This is a finite, same-source comparison, not a new physical-universality
claim or a claim that Bickford published this extension.

## Both native machines now instantiate the same relational theorem

The Bickford and Pitt source proofs each discharge the obligations of
`Observable.Refinement`, respectively through
[BickfordObservable.lean](BickfordObservable.lean) and
[PittObservable.lean](PittObservable.lean).

| Obligation | Bickford instance | Pitt instance |
| --- | --- | --- |
| Retained state relation | each ring stores its intended bit; rotation allowed | canonical one-hot marker state at checkpoint |
| Ordinary local transaction | individual double-switch and wire trace | query/compute/return protocol with actual writes |
| Terminal | explicit halt/capacity port and read all physical rings | terminal route supplies state, h scan head, S retained tape |
| Output soundness | partial decoder rejects absent ring | actual observer does not consult safe domain or source |
| Source terminal case | distinct explicit exit transition | explicit source halt-detection phase |
| Generic theorem | `BickfordObservable.observation_iff` | `PittObservable.observation_iff` |

Both theorems are instances of the **same** `Observable.observation_iff`.
The abstract theorem is independent of the component type, the topology,
the number of marbles, and the source instruction format. The concrete
execution models supply the relation and actual positive first-exit proofs.
The original proof objects retain the evidence and qualifications needed
to make the abstraction meaningful. Capacity and physical supply are still
separate obligations; for Pitt the shared instance is on a finite-safe
source domain with ideal replenished supply, rather than an unqualified
claim about stock hardware.

Next, finish a uniform-extension theorem for the reconstructed Bickford
model, check the two machines under a common observation projection, and
test the framework against the pre-existing UMC proof as a third independent
instance. Do not change that proof to manufacture an easy match.

[CompareHalts.lean](CompareHalts.lean) extends the commuting diagram all
the way to the terminal observation. Given one finite ordinary source
prefix and an unchanged-bit halt rule, `both_halt` constructs two native
terminal executions: the reconstructed Bickford primitive/wire trace
and the Pitt phase trace with an explicit finite reservoir. Both actual
observers return the same final head and finite tape. Pitt retains the
additional source-state label. There is no assertion that the Bickford
output knows that label. This proves the comparison over arbitrary
finite safe prefixes and binary transition tables, not just the unary
test example.

## Uniform finite memory on the reconstructed Bickford side

[BickfordExtension.lean](BickfordExtension.lean) now proves that adding
blank cells leaves every old non-capacity primitive/wire transition
unchanged (`widen_advance`) and preserves the actual event count of an
old finite prefix (`widen_primitive_prefix`). It also constructs a
sufficiently wide finite Bickford board for every finite ordinary
successful prefix of the shared one-sided source model with finite
initial support (`every_finite_shared`). The program's state count
is fixed; only blank memory grows. This is a proof about the ideal
reconstruction, not an unbounded physical kit or a previously published
Bickford result. Pitt's existing finite-prefix capacity result provides
the corresponding existence statement (with native protocol resources).
