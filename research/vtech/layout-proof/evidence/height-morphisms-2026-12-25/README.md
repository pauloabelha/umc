# L0 research: gravity potentials as layout transformations

**Scope.** These are exact results for the source-derived integer-height
relaxation of two small adder graphs, with a two-cell planning drop on
ordinary edges (not a measured stock property). No fitted physical
assembly, actual energy consumption, reliability, clearance, support
or stock mating is established. The existing VTech viewer and all
higher-layer proofs are untouched.

## 1. Change of layout as a morphism

Write edge slack as `s(e) = D(v) + g(e) - D(u) - c(e)`, where depth
increases downwards, c is the required height loss, and g is allocated
powered gain. A potential p on vertices induces

    D'(v) = D(v) + p(v)
    g'(u,v) = g(u,v) + p(u) - p(v).

Every edge slack is unchanged. On a path x→y, gain changes by only
p(x)-p(y); closed walks have exactly the same gain. Identity and
composition follow from zero and addition of potentials. Tight
layouts (slack zero everywhere) are related by such a transformation.

In the free path category, weights define functors to the one-object
category of the additive group of integers. Vertex components -p(v)
are a natural isomorphism: g(path)+(-p(y)) = (-p(x))+g'(path).
This is an interpretation of the checked elementary identity, not
a completed Lean category-theory library; nonnegative powered gains
and physical realization restrict the allowed representatives.
It is not a natural transformation of the complete operational state
machine or a claim of real-energy invariance.

## 2. Installed gain versus traversed gain

A longest cycle bounds the total installed nonnegative edge gain
because its edges are distinct. The tight assignments attain that
bound while every closed cycle receives its exact required gain.
A fixed single return must instead pay the maximum on every cycle.

| Source graph | Two-bit | Three-bit |
|---|---:|---:|
| Nodes/edges | 11/14 | 17/22 |
| Input pairs independently executed | 16 | 64 |
| Closed graph cycles | 6 | 12 |
| Minimum total modeled gain (cells) | 38 | 54 |
| Minimum component-anchor depth span at that budget | 8 | 12 |
| Single-return gain traversed, complete cycles | 912 | 12,096 |
| Tight-layout gain traversed, complete cycles | 776 | 9,552 |
| Reduction | 14.91% | 21.03% |

These are sums across the complete input suite, not joules or execution
time; final open halt segments are excluded. A two-cell rise per modeled
wheel suggests equivalent rises, not verified stock wheel counts.

For the compact certificates, any minimum-budget allocation puts zero
gain on every edge outside the critical cycle. Two such edges in the
2-bit graph impose an eight-cell anchor separation; three in the 3-bit
graph impose a twelve-cell separation. Explicit valid tight potentials
attain both lower bounds, and the direct M03/T10 mates retain zero gain.
This proves optimal anchor span at the minimum gain budget, not optimal
physical assembly height. Both graphs still need geometric placement.

## 3. A compositional interface

For an acyclic block with fixed internal edge costs and no powered
gain, compute the maximum required loss between each input/output
pair, with unreachable pairs represented by minus infinity. Series
composition adds losses and alternative connecting routes take max.
For a clean series separator, independent choices give
max(a+c,a+d,b+c,b+d) = max(a,b)+max(c,d).
This is standard max-plus path algebra (Baccelli, Cohen, Olsder,
Quadrat, [Synchronization and Linearity, 1992](https://www.rocq.inria.fr/metalau/cohen/SED/book-online.html)).
It is exact for these path constraints, not a claim that arbitrary
state-dependent behavior can be abstracted by max alone. The full
UMC interface must additionally preserve retained state, feasible
ports, and physical realization obligations. The simple algebra law
is checked; a general compiler using matrix-valued contracts remains open.

## Reproduce

Run from repository root:

    node research/vtech/lab/audit-height-morphisms.mjs > /tmp/height-morphisms.json
    cd research/vtech/layout-proof
    LEAN_PATH=. lean -DwarningAsError=true -o HeightBudget.olean HeightBudget.lean
    LEAN_PATH=. lean -DwarningAsError=true -o HeightMorphisms.olean HeightMorphisms.lean
    LEAN_PATH=. lean -DwarningAsError=true HeightThreeBit.lean
    python verify-morphism-certificate.py /tmp/height-morphisms.json

The audit executes the source-model adder graph; verifies sum, halt,
marble identity and all decrement-bank final bits; extracts weighted
ports directly from source; compares exact graph order and depth
assignments against Lean; checks the gain on each actual complete cycle.
Lean 4.24.0, warnings as errors. No sorry/custom axioms.

## Next gate

Apply these laws to separately qualified primitive blocks; preserve the
narrow waist at L2. Test the actual rocker, collector capture, lift
mates and supported paths. Turn height-contract witnesses into
exact stock placements and validate all physical obligations before
calling a graph a real VTech circuit. No higher gate is unlocked.
