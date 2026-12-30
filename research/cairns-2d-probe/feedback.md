# Can all translated wires replace one exceptional wire?

**Paper argument.** The obstruction below applies to a particular reduction. It leaves open both global halting on the grid and constructions that do not preserve the isolated feedback test.

## The experiment

Start with a periodic unary network of finite-state sites on the plane, finite range $r$ in the sup norm, and $q$ site types modulo a full period lattice $\Lambda$. Use the actual specified starting phases. An edge $e$ emits a cumulative $f_e(k)$ messages in its first $k$ contacts. All functions start at zero, are nondecreasing, and have ultimately periodic increments. Thus $f_e(k)=a_e k+O(1)$ with effective rational $a_e\ge0$ and a computable uniform error. Mark the edges with $a_e>0$. Each unmarked edge has a computable total cap, possibly nonzero.

Cut one orbit of feedback wires. Count the messages leaving each cut using a passive sink $o+t$ and denote its paired inlet by $i+t$, for $t\in\Lambda$. Reconnecting delivers each counted message once to that inlet. Sink counters are bookkeeping, and can be included in $q,r$ and in the work bound. Fix any finite **additive** preload $s$ on original sites only. Assume the open network on $s+n\delta_i$ halts for every $n\ge0$. Write $u(n)$ for its contact counts, $R(n)=u_o(n)$ and

$$
n_*=\min\{n\ge1:R(n)<n\},
$$

when this set is nonempty. In the closed experiment retain $s$ and put one extra message at $i$.

For stock $b$, a budget is a nonnegative integer vector $v$ satisfying
$$
v_y\ \ge\ b_y+\sum_{e:x\to y} f_e(v_x).
$$
Before the first attempted excess at $y$, all arrivals are bounded by the right side and $v_y$ have been consumed. Hence every legal prefix lies below every budget. A finite-support budget forces global halting. A complete run gives the least budget, with equality, and counts are monotone in the stock. Restricting a complete run to a set of sites and moving every outside arrival there to time zero leaves a legal complete run. This also works for cuts through wires.

Consequently the **single** wire at zero halts exactly when $n_*$ exists. Preloading a closed halt gives $n=1+R(n)$, while an open deficit provides a closed budget because $1+R(n)\le n$. Neither direction requires the output promise to be exact.

## A finite minimization fact

In a fixed finite network, the existence of a budget for a prescribed input is decidable. We will also minimize either total budget or an extra input $n\ge1$ subject to $v_o<n$. In either case the minimum, when defined, is bounded by a computable $L(1+\|h\|_1)$ for variable stock $h$ and fixed additional data.

Indeed, split each response into its finite prefix and residue classes, using a quotient variable on each class. With slack variables this gives finitely many systems $Az=b$ in nonnegative integers, including $h$ and the quantity to minimize as coordinates. Each solution is a coordinatewise minimal solution plus a sum of minimal elements of $\{z\ne0:Az=0\}$, by subtraction and induction on the sum of coordinates. Both lists are finite by Dickson's lemma (extract nondecreasing subsequences one coordinate at a time). Remove all homogeneous summands with zero $h$ coordinates. This preserves $h$ and cannot increase the objective. At most $\|h\|_1$ summands remain, proving the bound.

To find $L$, test successive integers for the statement that every feasible $h$ has a witness below the proposed bound. This is first-order additive arithmetic. For example, read binary tuples low bit first with zero padding, checking linear equalities by bounded signed carries. Boolean operations preserve finite automata, and for existential projection allow extra high columns with zeros on the retained coordinates before acceptance. This also decides each finite minimization by feasibility and search.

## The first deficit forces nearby output

**Claim 1.** There is a computable $L$ depending on the open description and $s$ such that whenever $n_*$ exists,
$$
n_* \le L(1+K), \qquad
K=\max_{\substack{t\in\Lambda\\0<\|t\|_\infty\le qr}}u_{o+t}(n_*),
$$
with empty maximum zero. A promised computable leakage cap just at the first deficit therefore decides whether any deficit exists. No work estimate or recurrence assumption is needed.

Let $D$ contain exactly the vertices with a marked path of length at most $q-1$ to $o$, including $o$ itself. Write $X$ for the exterior tails of marked edges into $D$. Each $x\in X$ begins a shortest marked path of length exactly $q$ to $o$. Its vertices are distinct. Two have identical period type. Delete the segment between them and translate the suffix to attach at the earlier vertex. This gives a marked path from $x$ to some $o+t$ with $0<\|t\|_\infty\le qr$. The shortened path may have length zero.

Along a fixed marked path, contact counts satisfy $u_{\rm end}\ge\alpha u_{\rm start}-\beta$ for effective $\alpha>0,\beta\ge0$, by composition. Thus every $u_x(n_*)$ for $x\in X$ is $O(1+K)$. The vector $h(n)$ of all arrivals from outside $D$ excludes the original stock. Its size is bounded by a constant times $1+\sum_{x\in X}u_x(n)$, since unmarked arrivals are capped.

Inside $D$ drain all outgoing edges to the exterior. Define $g(h)$ as the least $m\ge1$ for which this finite network with stock $(s+m\delta_i)|_D+h$ has a budget with $v_o<m$. Preloading proves feasibility at $m=n_*$ for $h=h(n_*)$. Any smaller feasible $m$ would give $R(m)<m$, since $h(m)\le h(n_*)$ and the projected run is least. Thus $n_*=g(h(n_*))$. The finite minimization fact gives the useful intermediate bound
$$
n_* \le L_0\left(1+\sum_{x\in X} u_x(n_*)\right). \tag{1}
$$
This proves Claim 1. The direction of the strict inequality matters. The proof provides no analogous test for a late positive excess.

## Reconnecting every wire

**Claim 2.** Assume $R(n)\ge n-d$ for a known $d\ge0$, at the **preloaded origin only**. Suppose either that the isolated launches have known linear work $\sum_x u_x(n)\le C(n+1)$, or that every site's output sequence is periodic from its first contact. If the all-wire closed experiment halts, then $n_*$ exists and is below an effective cutoff. Thus on the additional promise that single-wire success implies all-wire success, both questions are decidable by finitely many isolated launches.

Write $u^0(n)$ and $R^0(n)$ for the **bare** open experiment on $n\delta_i$. It halts by domination. Its translates give lower bounds independent of the position of the fixed preload. We will prove that for any rational $\epsilon>0$ there is a computable $D_\epsilon\ge0$ with
$$
 R^0(n)\ge(1-\epsilon)n-D_\epsilon \qquad(n\ge0). \tag{2}
$$

Let $U$ be the sites not reachable from $i$ by marked paths. Membership is effective. For a proposed endpoint, prescribe nonnegative integral multiplicities for the finite marked quotient edges, with the required net displacement and directed path balances. Require weakly connected nonzero support containing both endpoints, by finite enumeration of possible supports. These are additive constraints. An Euler trail exists by adding the closing edge, splicing tours and cutting back open. Include the empty path separately.

**Case 1. A marked path runs from $i$ to $o+t$ for some $t\ne0$.** Preload an all-wire halt to obtain the complete open run with stock $s+\sum_{j\in\Lambda} n_j\delta_{i+j}$, where $n_j$ counts feedback plus the extra seed, excluding $s$. Thus $n_0$ is one plus the output at zero and $n_j$ for $j\ne0$ equals the output at $j$. Take $j$ with $n_j=N=\max_l n_l$.

Compare with the bare launch of $n_{j+t}$ at $i+j+t$ alone. By balance and monotonicity, the larger run has at least $N$ more contacts at $i+j$. Because
$$
 f_e(k+\ell)-f_e(k)\ge a_e\ell-b_e
$$
uniformly in $k,\ell$, propagating differences along the translated path gives
$$
 n_{j+t}\ge R^0(n_{j+t})+\alpha N-\beta
 \ge (1-\epsilon)n_{j+t}-D_\epsilon+\alpha N-\beta,\qquad \alpha>0 .
$$
This remains true if $j+t=0$ because the extra chip only increases the left side. Taking $\epsilon=\alpha/2$ yields $N\le2(D_\epsilon+\beta)/\alpha$. The isolated launch on $s+n_0\delta_i$ returns at most $n_0-1$ by domination, so $n_*\le n_0\le N$. If a bare loss bound is assumed directly, the argument needs neither recurrence nor a work estimate.

The path test is finite. In the marked quotient, discard vertices not on any inlet-to-output walk. A cycle of nonzero displacement gives the path by repetition. Otherwise erase cycles and enumerate simple paths, comparing the lifted endpoints with $o$.

**Case 2. No such marked path exists.** Removing all feedback except zero preserves halting by the budget comparison, so $n_*$ exists on an all-wire halt. Every $x\in X$ is unreachable from $i$ by marked paths, by the deletion argument above.

**Periodic responses from the first contact.** Here unmarked edges emit nothing. When $s=0$ these $x$ have zero counts. For fixed $s$ their counts instead agree with $u(0)$, since the unreachable set is closed under marked predecessors. This settles Case 2 by (1).

For (2), the output must be reachable since $R(n)$ is unbounded. On reachable sites the fixed preload and all arrivals from $U$ form a fixed finite stock $h$ computable by simulating $u(0)$. Starting from a sufficiently large effective number $k$ of extra bare inlet messages, deposit at least $h$ by a finite legal prefix. For each required deposit use a simple marked path and plan backwards, choosing enough whole periods at each intermediate site, including the source, to supply the next prescribed count. A deposit at the source needs no move. Distinguish the extra messages for this prefix and leave any surplus pending. Every fired site ends in its original phase. Hence $R^0(n+k)\ge R(n)$ by continuing from that stock. This gives $D_\epsilon=d+k$ even at inputs below $k$, since bare output is nonnegative.

**Transients with a linear work bound.** The following argument applies to $u$ on $U$ and also to $w=u-u^0$ on the whole plane, in either case restricted to any one marked quotient component at a time. In the first application write $w=u$ on $U$. Both fields are nonnegative and have sum at most $C(n+1)$. For each rational $\epsilon>0$ we prove an effective bound
$$
  w_z(n)\le\epsilon n+B_\epsilon.
$$
For the difference field this gives (2) with $D_\epsilon=d+B_\epsilon$, including $n=0$. For $u$ on $U$ in Case 2, take $\epsilon$ such that $L_0|X|\epsilon\le1/2$ in (1) and absorb this term into the left side. If $X$ is empty, (1) already suffices.

Process strongly connected components of the finite marked quotient in dependency order. In the current component write $P$ for its internal marked linear operator on the lift and $A$ for its finite matrix summed over displacements, with rows indexed by destinations. Let $E$ be one plus the sum of the preceding component maxima of $w$ on its domain, counting empty maxima as zero. The induction hypothesis gives $E$ arbitrarily small linear slope with effective intercept. In both applications the domain contains every marked predecessor. The varying stock is absent on $U$ and cancels in the difference of the two balance equations. Bounded edge errors remain bounded under subtraction, so
$$
 w\le Pw+cE\mathbf1 .
$$
All constants account for the finite stock $s$, transient errors and unmarked caps.

- If $\rho(A)<1$, take maxima of $w$ by type and multiply by the nonnegative $(I-A)^{-1}$, giving an $O(E)$ bound.
- If $\rho(A)>1$, even on the whole component $u\ge Pu-c'\mathbf1$. For each type $a$, some power has $(A^k)_{aa}>(2rk+1)^2$. Indeed a positive Perron vector forces some term in row $a$ of $A^j$ to grow at least as a fixed positive multiple of $\rho^j$, and appending one of finitely many positive return paths yields a diagonal term with bounded extra length. Rational search finds $k$. Hence some displacement coefficient of $P^k$ from $a$ to $a$ exceeds one. Iterating the lower bound and using a site of maximal count of that type gives $M\ge\lambda M-c_k$ with $\lambda>1$, an absolute bound.
- If $\rho(A)=1$ and all cycles have zero displacement, the component splits into finite lifted copies. Path displacements between any two fixed types are unique by appending a return path. For the actual run on a copy, let $b$ be all external arrivals including initial stock. Then $u=Au+b+O(1)$ there. A positive left Perron vector kills $I-A$, so $b\ge0$ is uniformly bounded. Preload and apply finite minimization to total budget, bounding $u$ and thus $w\le u$. This argument does not assume that a difference of two least solutions is least.
- Otherwise $\rho(A)=1$ and a cycle has nonzero displacement. Choose $Ah=h>0$ rational. In this component on the chosen domain let $m$ be the maximum of $v_z=w_z/h_z$ and $Q_{zy}=P_{zy}h_y/h_z$. The rows sum to one. If $m>0$, begin at a maximizing site. For any positive predecessor weight,
  $$
  m-v_y\le (m-v_z+c''E)/Q_{zy}.
  $$
  For each chosen integer $k$, find $k$ distinct predecessors by tracing backwards to the moving cycle and repeating it. All remain in the domain. Iterating this inequality gives $v_y\ge m-c_k E$ at all $k$, with an effective constant uniform over the finitely many starting types. The work bound yields
  $$
  m\le C(n+1)/(k\min h)+c_k E.
  $$
  Choose $k$ first to make the first slope as small as required after multiplying by $\max h$. Then request a sufficiently small slope for $E$. The intercept may grow with $k$.

This completes the induction. All estimates are conditional on the stated open runs and computable from the supplied descriptions and promises.

## What planarity adds without a work bound

Take Case 2. If the marked backward cone of $o$ is finite then $X$ is empty. Indeed, a shortest marked path of length $q$ would contain a segment between distinct translates of one type and its backward repetitions would give infinitely many predecessors. Thus (1) suffices.

If the marked forward cone of $i$ is finite, every edge leaving it is unmarked. For sufficiently large computable $n$, each tail of such an edge receives enough contacts to exhaust that edge's finite cap, by the marked path lower bound from $i$. Simulate the first such guaranteed input. For all larger inputs the outside receives the same boundary stock, so preloading gives the same outside least counts. The remaining finite inside problem has fixed outside arrivals and a single varying input. Its least counts are definable in additive arithmetic by minimizing budgets. Thus either sign of deviation from identity is decidable here.

If both cones are infinite, each contains repeated lifts of some directed quotient cycle of nonzero displacement. In a planar periodic drawing every displacement of such a forward cycle must be parallel to every such backward displacement. Otherwise repeat both cycles in both directions and choose linear coordinates sending their displacements to the two coordinate vectors. The paths stay in bounded horizontal and vertical strips, so inside a large square they contain opposite-side crossings which must meet. A planar drawing makes this a shared vertex. The meeting gives a marked route from $i$ to a translate of $o$, since one may translate the finite prefix and suffix along their cycles. If its displacement gives $o$ itself, traverse the forward cycle once more and translate the suffix. This contradicts Case 2. The cones can still interact through unmarked edges.

**Limit.** The argument bounds a first isolated deficit when all-wire feedback succeeds. A small isolated deficit alone does not imply that the all-wire system halts. Deciding whether activity at bounded counts spreads through infinitely many ports is a separate question. The proof neither implements an isolated wire nor forbids other uses of finite seeds.
