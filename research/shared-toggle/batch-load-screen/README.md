# Can the same helper count trip both barrels?

Scope: independent preflight for the [resident-helper relay](https://github.com/pauloabelha/umc/tree/b3cedc2ab8b4e445432c2450eff29bd9556c1db4/research/shared-toggle/relay), not a stock demonstration. No manufacturer mass or trip threshold is assumed. Threshold and load data must use the same units. Under an additive **static** model, assume each barrel releases at or above its actual threshold, which is somewhere in its supplied closed interval. Feed geometry, arrival order, dynamic tipping, emptying and resetting are outside this model.

## Candidate rule, frozen before enumeration

For each barrel, let `[lo, hi]` bound its threshold, `[c0,c1]` bound the control load and `[h0,h1]` bound one helper load (strictly positive). For a count `m ≥ 1`, the least full load is `c0+m*h0`. The greatest partial load is the larger of `m*h1` (control missing) and `c1+(m-1)*h1` (one helper missing); positivity rules out every smaller subset. Both partial loads must lie **strictly** below `lo`, and the full load must reach `hi`.

For integer units this yields an inclusive interval from
`max(1, ceil((hi-c0)/h0))` through
`min(ceil(lo/h1)-1, ceil((lo-c1)/h1))`.
A pair passes only if its two intervals overlap. Choose the smallest count in the overlap if minimizing marbles; it does not necessarily minimize alternating distributor levers. The formula is exact for the rectangular uncertainty model, not for correlated or impact-driven behavior. An empty interval rejects the stated *robust static model*, not all real geometries.

## Falsification

Run `python3 screen.py`. The test compares the interval prediction against explicit admissible control loads, per-helper loads, thresholds and all subsets of the full load. Tiny integer grids are intentional; test inputs are synthetic. It also checks a pair that each has a solution alone but cannot share a helper count. Never substitute this preflight for mixed arrivals in a legal stock layout.
