# Replaying the entrance protection experiments

Run the suite from the repository root with Python 3.10 or later and assertions enabled.

```sh
python3 prior-art/protection-experiments/run.py
```

The runner uses only the Python standard library. It checks the SHA-256 hashes of seven inputs from [the original label-cut revision](https://github.com/pauloabelha/umc/tree/56ce4a67b2a8143b48c8cdad3b105e5c6da17c09/prior-art), copies them into a temporary directory, and runs both the archived and patched replay there. It compares each run with its recorded output and reports the first discrepancy. No tracked file is rewritten. If your local archive has changed, use a clean copy of that revision.

```sh
python3 prior-art/protection-experiments/run.py --prior-art /path/to/clean/umc/prior-art
```

The original replay uses its own [archived output](../label-cut/reviewer_replay.txt). The six other transcripts are in [evidence](evidence/). Run any of the four standalone programs directly to check just that family. The witness program accepts `--limit` and uses 100 in the recorded run.

## Archived examples and the original table

[check_certificates.py](check_certificates.py) replays the four archived circuit certificates using the original [language routines](../selective-insulation/native_examples.py). The minimum search stopped after 24 of 46 interface–mask cases. The new loop evaluates all 46 and all 132 combinations with retained stores. Every declared interface already works. Exposing all inlets forces both repair ports in Pitt's example and both switch entrances in the cross-wired pair.

The original [reviewer replay](../label-cut/reviewer_replay.py) allocates paused stores only for edges that do not enter the target. [complete_table.patch](complete_table.patch) also initializes the unused paused stores for target edges, as in the complete table of the original paper. The two runs agree on the same 27,875 graphs and 127,884 graph–mask pairs. Each also checks 32,768 table–mask–start triples for the word-endpoint criterion. Count each family once.

## Scope of the finite checks

| Program | Cases | Comparison |
| --- | --- | --- |
| [constant_reset.py](constant_reset.py) | Seven stars, 87,376 masks. 75 simple graphs, 16,932 masks. | Fixed and uniform safety, with shortest failures of two and one letters respectively whenever unsafe. |
| [constant_reset.py](constant_reset.py) | 28,572 directed graphs, 527,742 graph–label-mask pairs. | Compare connectivity with the existence of a forbidden interruption. Repeat with all controls protected, giving 1,055,484 checks. |
| [witness_bounds.py](witness_bounds.py) | 5,050 completing examples and 99 examples with divergence. | Breadth-first search finds shortest lengths `N + q − 1` for every `1 ≤ q ≤ N ≤ 100` and `n² + 1` for `N = 2n + 1` with `2 ≤ n ≤ 100`. |
| [witness_bounds.py](witness_bounds.py) | 4,096 primitive tables, four masks and two starts each. | All calls complete in 2,048 tables. The maximum finite separating distances in these tables are two for one residual class and three for two. |
| [local_states.py](local_states.py) | 32,352 small binary networks, 129,408 masks. 1,500 generated networks, 320,904 masks. | Compare local implications and bipartite minimum cover with full-store reachability and exhaustive optimization. |
| [local_states.py](local_states.py) | All 512 labelled 3-by-3 bipartite graphs, 32,768 projected masks. 1,528 oriented subcubic cases, 36,470 projected masks. | Compare explicit networks with the vertex-cover predicate on the relevant public inputs. |
| [short_calls.py](short_calls.py) | 3,750 one-bit programs with initial conditions and 1,500 larger generated cases. | Of 5,250 cases, 1,490 reach the goal. All 10,500 simulations agree with source reachability at the empty mask. Both encodings pass the structural visit checks. |

The directed sample exhausts edge sets of size at most four, three and two for the respective (vertex, colour) counts (3,3), (4,4) and (5,5), with no outgoing target edges. It adds 1,000 random multigraphs using seed 101. The binary sample exhausts the two-input layout in `small_networks`, with one private exit row per site and every permitted update, then uses seed 239017 for larger cases. Residual pairs occur in zero of the small networks and six of the generated networks. The separate 3-by-3 screen exercises all possible bipartite edge sets. The read/set simulations use seed 335.

## Relationship to the Lean proofs

The scripts provide finite comparisons and do not execute Lean. The following differences matter when reproducing the counts.

- [ResetCut.lean](../ResetCut.lean) uses both orders of each pair of distinct colours and a padded cycle of `mn + 1` slots at each vertex for `m` colours and `n` vertices. The Python encoder uses one order, cycles over present compressed edges and routes empty lists to a dead store. The counts of stores and primitive rows therefore differ. [ResetCompiler.lean](../ResetCompiler.lean) verifies a separate executable compiler for the padded construction. The Python star also has an unused control for the central label.
- [SharpLinear.lean](../SharpLinear.lean) counts stores down from `N − 1`. Python counts up from zero. For `q = 1` the Lean clock wraps around and the exceptional p call returns to x at the exceptional store, then resets. Python keeps the last x state fixed and returns to x at the initial store. Its completed exceptional p call ends at store 1 when `N > 1`. Both first admit the forbidden letter (p,x) on observation N. The separate two-cycle test corresponds to [SharpQuadratic.lean](../SharpQuadratic.lean).
- [BipartiteRealization.lean](../BipartiteRealization.lean) sends an enabled selector directly to the public right input. The Python converse first sets the right bit through a private port. A later public call can then return to the right input. Both realize the same cover constraints. Projected masks range over vertex inputs only because no selector receives feedback.
- The ternary Vertex Cover screen in `local_states.py` is a separate construction. [LocalThreeStates.lean](../LocalThreeStates.lean) and [LocalThreeVisits.lean](../LocalThreeVisits.lean) concern the read/set simulations checked in `short_calls.py`. The scripts compare finite runs and bounds on visits. They do not establish any complexity-class lower bound or validate a physical mechanism.
