# Why the direct-read room needs a third material sorter

Two coalescence screens found no smaller nearby room, but those screens cannot
establish a lower bound on other wirings. The following structural statement
does: **in the direct-read normal form, a safe two-marble through call that
reaches the shared data lever requires a third reachable material sorter.**
This excludes every design in that normal form using only the two direct read
sorters, however many ordinary alternating levers it contains.

## The assumptions and the argument

The barrel releases both marbles at the same destination. A lever reads one
shared local next-outlet bit, sends either marble to that outlet, and flips the
bit. Its effect does not depend on material. At each contact either marble
can move if its local piece permits it, until the first exit. In a T call,
control must not contact data lever D, leave through read exits 0 or 1, or
lose the resident helper to any exit. A successful T must reach D with its
helper. Although the completed-call specification normally prohibits a
control *contact* at D, control *arrival* there is already unsafe: with both
marbles present an immediate control contact is a permitted schedule.

The S (read) normal form places a material sorter on each data arm, with
fixed control destinations 0 and 1 respectively. Now suppose every sorter
reachable by control in a T call is of that direct read type.

1. Until a material sorter acts, the dynamics is invariant under exchanging
   the two marble labels. This includes the joint barrel release and both
   choices of which marble hits an ordinary lever next. The exchanged
   schedule begins at the same state, since the two positions coincide.
2. If control reaches a direct read sorter, schedule its contact immediately:
   it exits at 0 or 1, violating T safety.
3. If the helper first reaches a material sorter, the preceding blind history
   can be exchanged. Control then reaches that same sorter, giving the same
   contradiction. Consequently every reachable T path is blind.
4. If the helper reaches D on such a path, the exchanged blind history brings
   control to D, violating safety once more.

Thus at least one **actually reachable** control sorter must have a control
outlet other than read exits 0 and 1. Since the two read sorters have
different fixed control outlets, the new sorter is physically distinct from
both. In the existing room it is X, after B, while L and R are the two read
sorters. This is an information-routing obstruction, not a consequence of
the particular number of Boolean phase levers.

The proof does not assume T lasts exactly two releases or impose a time bound;
it only needs the fresh joint start and the stated safety/reachability
conditions. The bound can fail outside the normal form: e.g. if the two read
outputs are decoded downstream by stateful routing, if the barrel dispatches
the materials differently, if an oracle restricts contact order, or if the
pieces can distinguish material during an ordinary lever crossing. Such
architectures need their own analysis. Neither total component minimality,
stock-kit universality, nor mechanical feasibility follows.

## Kernel-checked statements

See [SorterNecessity.lean](SorterNecessity.lean).

* `blind_swap`, `swapped_prefix`: explicit paths commute with exchanging
  the two materials up to the first discriminating step.
* `no_control_sorter`, `no_helper_sensitive`,
  `every_actual_prefix_blind`: prove the impossibility from actual local
  transition constructors, not a stipulated macro.
* `no_helper_data`: constructive obstruction, no axioms.
* `reachable_nonread_sorter`, `three_sorters`: classical existential
  lower bound, standard Lean axioms only.
* `incumbent_preserves`, `incumbent_safe`: independent invariant of the
  explicit incumbent wiring, covering every T prefix from either fresh bit.
  `incumbent_reaches_data` constructs a real three-event prefix, and
  `incumbent_requires_three` applies the same theorem to that network.

The generic relational model has the same B, D/C/H and X/L/R tables as
`replay.py` (lever IDs 0/1/2 and material sorter IDs 0/1/2 are distinct
typed places). The next-outlet bit convention is unchanged.

[SorterCorrespondence.lean](SorterCorrespondence.lean) now proves the
operational connection to the actual native `OneBarrel.lean` module.
`step_options` characterizes every relational step by the executable set
of enabled contacts. `control_corresponds` and `helper_corresponds` prove
the exact local motion and Boolean state updates. `step_iff_native` then
equates all relational successors to the native two-priority tick, under
the first-exit guard on **both** marbles. Unlike raw tick, the guarded
relation never continues after an external exit; the original successful
runs never lose the helper, so this does not change their admitted
behavior. `encode_injective` preserves both positions, all three bits,
and the exact terminal channel. `reach_iff_native` extends the one-step
equivalence to arbitrary finite prefixes from any native initial room
state, including all three pending return stages. No time bound or
completed-call oracle appears in this proof.

The original native proof establishes the stronger bounded successful
completion and repeated calls. Running `check.sh` checks both lower
bound and correspondence alongside native replay and compiler examples.
No physics backend or geometric qualification is altered.

## A sharper statement: material-neutral components do not count

[FirstDiscriminator.lean](FirstDiscriminator.lean) sharpens the symmetry
argument without assuming that every part named a sorter separates its
materials. A sorter with equal control and helper destinations is just
another neutral event. The neutral relation therefore includes barrel
release, both lever contacts, and both contacts of any equal-outlet sorter.

The first non-neutral event of any finite prefix must be a sorter contact
whose two destinations differ. If there is no such event, the entire
prefix can be exchanged, and T safety precludes the helper ever visiting D.
A first effective discriminator must therefore exist. More strongly, it
is accessible to **either** marble along a neutral prefix. This is an
explicit witness from the reachability relation, not an assumption that a
named part is doing useful work. Its control outlet cannot be either
direct read exit, which proves the stronger three-sorter bound; no
finiteness or bound on the number of neutral components is needed.

There is a further causality constraint. Before the first effective
discrimination, the data bit is unchanged: a neutral control D arrival
violates safety directly, and a neutral helper D arrival violates it
after exchanging the history. If all control terminals are required to
show the changed bit (a stronger explicit contract than the earlier
safety condition), the first discriminator cannot route control directly
to **any** terminal, even the nominal T exit. The sorter does not change
the data bit. The helper's destination must also remain internal, by
the no-loss condition. Thus this first effective discriminator is an
internal separation of the two control histories, not a terminal output
decoder. In the incumbent the shared release places both marbles at X,
and X's two arms lead to the separate C/H levers.

Kernel-checked declarations: `neutral_swap`, `neutral_or_first`,
`first_control`, `first_helper`, `requires_first`,
`three_sorters_effective`, `neutral_data_unchanged`,
`first_control_internal`, `first_helper_internal`, `incumbent_first`.
The stronger internal-control result explicitly assumes `TerminalWrite`;
it is not claimed merely from `Safe`. All statements use the prior
relational model and its checked native correspondence. No claim about
physical separation, number of phase levers, or global minimum follows.
