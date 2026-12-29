# Can a switch forget the order and still report it?

[The paper](../../../prior-art/marble-rush-fun-edition/FUN.pdf) gives the experiment on pages 3 and 6. [Prior art](PRIOR-ART.md) explains which claims survive comparison with earlier work.

Begin with the data bit zero, phase levers zero and the helper at home. Sense flips the bit and reports its old value. Through flips it silently. Give the second command at the first exit, then let the helper get home.

| Order | Left arm | Right arm | Exits | Final bit |
|---|---|---|---|---|
| Sense, through | control | helper | 0, through | 0 |
| Through, sense | helper | control | through, 1 | 0 |

Every part has the same visit count in both experiments. The data fork sends the first visitor left and the second right. Only their identities change there. The two arm sorters route those visitors differently. Repeating the pair makes the exit-count gap as large as desired.

## The mechanical test

Compare two conservative observations with equal initial inventories and per-port supplies. At each site pair departures by ordinal number until one run has no more. Let C count paired departures with different destinations. If X sums positive excesses at distinct exits, then

    X ≤ C + Σ_v max(held₂(v) − held₁(v), 0).

Feedback disappears from this inequality because the internal arrival excess occurs on both sides of the balance. Both coefficients are sharp for arbitrary snapshots. One site can send c+h marbles left in the first run and send c right while holding h in the second.

The same table of requests can have many implementations. With at most H marbles inside, r repetitions of a returning pair with exit gap one force at least r−H changed destinations in any such implementation. If every site has the same final inventory on the two sides, the bound improves to r. A change counts an observed routing decision. Neither the number of distinct parts nor the minimum number of sorters follows from this inequality. The direct-read minimum has its own proof.

## The finite table behind the test

Use a total deterministic table with a chosen start s, finitely many states and exits, and a path between every two states. Each transition emits a vector of nonnegative integer counts g(q,a). Compare only words with identical request multiplicities, written as `List.Perm` in Lean. Three conditions are equivalent.

1. All such comparisons from s have uniformly bounded output differences.
2. All such comparisons that return both runs to s have zero difference.
3. There are rational vectors M(a) and φ(q) with

       g(q,a) = M(a) + φ(next(q,a)) − φ(q).

**Proof.** Repeat a disagreeing pair of loops to contradict 1. For 2 ⇒ 3, repeat a single letter a until a state recurs and append a common return to s. The longer and shorter loops x and y differ by k extra copies of a, with k positive. Set M(a) to their output difference divided by k.

To see why this rate works on every loop, suppose u and v are loops and u contains n extra copies of the word aw as a multiset. Compare u repeated k times followed by n copies of y against v repeated k times followed by n copies of x. The extra a's cancel. The remaining excess is kn copies of w. Induction on the length of aw, using 2 in the empty case, gives the output difference as n times the sum of the rates in aw. Taking v empty determines the output of every loop.

Subtract the letter rates along any path from s to q. Two paths have equal residual sums because appending the same return makes both residuals zero. Their common residual is φ(q). Appending one step gives 3. Conversely, summing 3 makes the intermediate potentials cancel. The two final states determine the gap, so it is bounded. The Lean proof needs no finite enumeration of the input alphabet.

The paper uses a shorter proof for the endpoint conclusion alone. It only needs the two return paths. A device that reports the preceding request shows why order dependence by itself is insufficient. Its difference can be one, but never grows. Connectivity matters too. If the first letter selects one of two absorbing states, one scoring every later step and the other scoring nothing, differences can grow without any nonempty return to the start.

This characterises bounded count differences. Physical realisability is a further question. For example a one-state table reporting two arrivals per input passes this test but exhausts any finite initial stock with only one marble supplied per request.

## Finding two actual experiments

For one observed exit, encode each transition by its destination state and count. Run from this directory with Python 3.10 or later.

```python
from forest import analyse
print(analyse([[(1, 1), (1, 0)], [(0, 0), (0, 0)]]))
# Certificate(unbounded=True, left=(0, 1), right=(1, 0), gap=1, inspected=1)
```

In the unbounded case both words return to the chosen start. In the bounded case the returned gap is the exact maximum over all anagrams. Taking the full range of φ can overestimate it because some endpoint pairs are impossible. See `test_unreachable_combinations`.

Both words have length at most n(3n−1) for n states. The algorithm in Appendix A stores actual words on the edges of a forest. At a shared endpoint q, insert the same path R from q back to s on each side. Two comparisons (x,y) and (u,v) with endpoints (p,q) and (q,r) become (uRx,yRv) with endpoints (p,r). Their signed gaps add. This operation turns a failed consistency check into a pair one can play back.

The Lean proof checks the length theorem independently. It admits all short edges, then uses the fact that a growing equivalence relation on n elements has at most n−1 strict merges. Short cycles of weight zero let one erase repeated vertices while preserving the score. The Python implementation and its polynomial running time are outside the Lean proof. For the scored Černý example the exact minimum returning length is n². The optimal general constant remains open here.

## Reproduction and proof guide

```sh
cd research/shared-toggle/discrepancy
lake build
./check.sh
bash ../one-barrel/check.sh
```

The first two commands after changing directories use Lean 4.24.0 and the standard library. The standalone check compiles into a temporary directory with warnings as errors, prints axiom dependencies, runs the two-order replay and executes the Python tests. Only standard logical axioms occur. The last command rebuilds the existing universality development and checks the original local and network simulations.

| Claim | Proof or experiment |
|---|---|
| Counts, changing destinations, sharpness | [Routing.lean](Routing.lean) · `routing_bound`, `routing_required`, `routing_sharp` over [Balance.lean](../universality/Balance.lean) |
| Returning pairs, rational rates, repetition | [Discrepancy.lean](Discrepancy.lean) · `returning_test`, `bounded_iff_potential`, `witness` |
| Supplies, hidden inventory, switch and delay | [Mechanics.lean](Mechanics.lean) · `routing_witness`, `fixed_requires_potential`, `switch_fails`, `delay_bounded` |
| Quadratic upper bound and finite optimum | [Short.lean](Short.lean) · `short_experiments` with [Walk.lean](Walk.lean) |
| Quadratic lower bound and attaining pair | [Cerny.lean](Cerny.lean) · `wheel`, `lower`, `attained` |
| Algorithm and independent checks | [forest.py](forest.py), [test_forest.py](test_forest.py), [compare_orders.py](compare_orders.py) |

For the rest of the paper, paths below start in [universality](../universality/) or [one-barrel](../one-barrel/) as indicated.

| Step | Source and declaration |
|---|---|
| Counter | one-barrel/Counter.lean · `no_counter`, `count` |
| Three sorters | one-barrel/SorterNecessity.lean · `three_sorters`, one-barrel/SorterCorrespondence.lean · `reach_iff_native` |
| Phase levers | one-barrel/ControlPhase.lean · `controlLeverNecessary`, OnePhaseRoutes.lean · `arbitrarySortersAnyPhaseImpossible`, OnePhaseReplay.lean · `paired` |
| Two meetings and reuse | universality/OneBarrel.lean · `meetings`, `reuse_cost` |
| Network boundary | universality/OneBarrelSimulation.lean · `project`, `agreement` |
| Direct compiler | universality/Flag.lean · `ask_ok`, Dispatch.lean · `call_exact`, Design.lean · `instruction_exact`, Direct.lean · `Direct.universal` |
| Fixed interpreter | universality/CockeMachine.lean · `macro_step`, Interpret.lean · `interpret`, Full.lean · `Seven.universal` |
| Finite strip and output | universality/OneBarrelCapacity.lean · `capacity`, `terminal`, UniversalRead.lean · `readUniversal_ok` |
| Batch | universality/Load.lean · `three_loads`, SelectorFlow.lean · `exact_orders`, `selection_last`, OneBarrelBatch.lean · `Group.direct`, `Group.universal` |

**Checks on 29 December 2026.** Python 3.12.16 replayed 90 sense-first and 225 through-first histories per starting bit, 630 in all, using the original contact rules. All reached the predicted exits and restored the starting configuration after the final return. All 57,124 strongly connected binary table/start cases through three states with binary scores agreed with the independent rational test. For all 5,132 bounded cases a dynamic program checked the maximum through the proved cutoff. All 51,992 unbounded certificates replayed. Ten tests also cover 2,208 seeded larger cases and explicit families. The existing one-barrel checks passed, including the 560 first-exit histories and five complete terminal records. At the repository root, `npm ci`, `npm test` (174 passing) and `npm run build` passed with Node 24.24.0 and npm 11.21.3. Vite warned about large chunks. No physical trial was performed.
