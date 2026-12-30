# Proof audit of the acyclic binary meter

This argument concerns the implementation tested by `dyadic.py`. It starts from the finite-clause digit problem. It makes no claim that the three-rail wiring or its binary expansion is planar.

## Alphabet and endpoint checks

Let d ≥ 2 be the original base. Choose the least power of two B ≥ d. Define a map on digits that fixes 0 through d−2, sends B−1 to d−1, and sends any remaining digits to 0. Pull back each of the three Boolean digit predicates of every clause and the root rejection predicate along this map. Each clause predicate still agrees at 0 and B−1. The root test may distinguish these endpoints. The map is onto and preserves zero. Applied pointwise to an eventually zero string, it gives an eventually zero string, and every such string over the old alphabet has a finite-support lift. This proves equivalence of existence of a valid word. The integer encoding a particular word can change. The number m of clauses stays fixed.

## A local check without division by three

Let D be the least power of two at least m+1, and F the least power of two at least 3m+1. For each rail r in {1,2,3}, put A(x)=x−⌊x/Bʳ⌋. On a positive layer, the emission to the test for a predicate p is cumulative count

    U(x) = 4A(x) + p(x mod B) − p(0).

This starts at zero. At every unit increment A gains one or stays fixed. In the latter case the digit wraps from B−1 to 0, where the correction is unchanged. Thus the increments are nonnegative. They repeat every Bʳ inputs. The three contributions merge into a unary divider that emits

    floor((u + bias + 1)/4),   bias = sum of predicate values at 0.

The all-blank triple is allowed, so bias ≤ 2 and zero inputs give zero outputs. The sum of predicates is between 0 and 3. Adding one before dividing therefore contributes one excess precisely when all three predicates hold. At level 0 the test is deliberately disabled. The senders emit 4A(x) each and the gate divides the sum by four. This preserves the baseline.

## Accumulation and correction

Each rail also forwards every Bʳ-th input to the next layer and sends m(D−1) copies per input to the local return node. Write Sᵢ for the sum of the three incoming rail counts and vᵢ for the number of violations there. The test outputs sum to m(Sᵢ−Sᵢ₊₁)+vᵢ. Together with the copies and the next return Yᵢ₊₁ this gives

    Yᵢ = ceil((Yᵢ₊₁ + m(D Sᵢ−Sᵢ₊₁) + vᵢ)/D).

Induct from beyond the last active layer. Then Yᵢ=mSᵢ+eᵢ, where eᵢ is one if some violation occurs at depth i or deeper and zero otherwise. The only extra input to the ceiling is vᵢ+eᵢ₊₁, between 0 and m+1 ≤ D. Even the upper endpoint contributes only one.

Let b(n) indicate root rejection. The correction C(n)=(F−3m)n+b(n)−1 joins the return *after* the last ceiling. Since b(0)=1, C(0)=0. Increments are nonnegative because F−3m≥1. They repeat every B² inputs. The final floor division by F gives

    floor((Y₀ + C(n))/F) = floor((Fn + e₀ + b(n) − 1)/F).

The output is n−1 exactly when the word is valid, and n otherwise. If m=0 then e₀ is identically zero, and D=F=1 causes no exception. A legal word always has n>0. These are totals. The output produced by one extra input can be zero, one or two.

## Binary expansion and ordering

All outlet periods at a site are powers of two, so a common period is their maximum. For period 2ᵏ take k levels of alternating forks, initially selecting left. On serial receipts the low-order bit of the zero-based receipt index selects the first child, the next bit selects the next child, and so on. Each branch sees every other receipt of its parent. Thus the physical leaf has the bit-reversed index. Attach the desired output multiset to that leaf using a tree of binary copiers, a wire for one item, and an absorbing outlet for no items. No padding or return arc occurs. Period one needs no selector.

The local network is finite and acyclic. With N external inputs, any partially executed order has produced no more on any given outgoing wire than the fully drained serial result for N. Induct through the internal DAG using that each cumulative output count is nondecreasing. Once drained, each internal site and output has its prescribed count. Different branches can finish in different orders. Neither chronological preservation nor a bound on relative delays is required.

The open strip is acyclic because paths go from the head to increasing rail indices, then possibly through a test, then through decreasing return indices, then to the last divider and terminal. Each intersite edge increases the stage order used in `architecture`. That order alone does not exclude an infinite trajectory. For n external inputs the prefix bound above gives at most ⌊n/B^(ri)⌋ receipts on rail r at depth i, by induction on depth. No unused zero-input gate produces anything. This confines every legal execution to a common finite acyclic region and bounds its total work. A maximal run drains and has the computed output.

When the terminal is returned to the head and one extra message is injected, a finite drained history with n head receipts preloads n inputs in the open strip. Necessarily n=1+output(n). Conversely, any positive n satisfying this equation provides a finite fixed firing budget for the closed network by taking the drained counts of the open strip and reconnecting its output. First overrun of any coordinate is impossible, since by that time all predecessors have sent at most their budgeted totals. Hence all maximal runs drain. This reasoning does not require that an entire macro execute atomically.

## Evidence limits

The checker verifies the local adjacency and period conditions at the head and levels 0, 1 and 2. The positive-level pattern repeats. Finite trials exercise interleaved branches, closed feedback, endpoint remapping and algebraic negative controls. A bounded prefix by itself does not certify nontermination. The argument above is a mathematical audit of the implementation, independent of any claim about which statements have been formalised.
