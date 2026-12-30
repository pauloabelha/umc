# What a single extra message can do

All sites below are ordinary nearest-neighbour unary processors. A sender cannot identify its incoming wire. The constructions use only cumulative contact numbers, never simultaneous arrivals.

## A local offset is easy

A periodic divider with one output every $D$ contacts has response $\lfloor z/D\rfloor$. Supplying $D-1$ initial messages at that divider changes its total output to
$$
                 \lfloor(z+D-1)/D\rfloor=\lceil z/D\rceil .
$$
The preload has no output on its own. This local shift is permanent as a comparison of the two cumulative laws. No translate need be altered. In particular a proposed theorem saying that finite input can never distinguish a site would be false.

There are two different demands in [Appendix D](../one-marble-two-marbles/periodic.tex). One divider can be initialized. But a test at unknown depth can need a bias at **every active level**, with the slow lane active through $\lfloor\log_b n\rfloor$ for positive input $n$. Preloading a fixed list of dividers cannot cover arbitrarily many of them. Unconditional ceiling on the whole return tail keeps a single returning message alive forever. The detector in that appendix can issue a single burst at each newly enabled site, which is allowed for transient processors. [The revised checker](../one-wire-three-marbles/checker.tex) avoids the detector in the open case.

Here is a precise restriction on emulating the detector itself. Assume every local cumulative law has periodic increments from zero and all tested open launches finish. Fix all other preloads and vary one input $k$. If there is a positive-mean path from that input to the measured outlet, the outlet receives at least $\alpha k-\beta$ for some $\alpha>0$. Without such a path its count is constant, since every zero-mean edge is identically silent and the unreachable sites are autonomous. Thus an independent enable with a bounded, nonconstant **total** output such as $(D-1)[k>0]$ cannot be realized this way. This even excludes a separate enable implementing $\lfloor(z+(D-1)[k>0])/D\rfloor$ for all $z,k$, by fixing $z=1$ and $D\ge2$. It does not exclude compensation inside an unbounded data stream.

## A one-chip switch with linear leakage

The following transient example is fully periodic with period one horizontally and four vertically. Index columns by $j\in\mathbb Z$. The four rows are $A,B,C,D$ in increasing vertical order. Repeat this block without changing the wiring or phases. Crossings and long wires are unnecessary.

| Processor | Cumulative rule implemented by successive contacts |
|---|---|
| $A_j$ | On the first contact send one to $B_j$. On each later contact send one east to $A_{j+1}$. |
| $B_j$ | Only on the second contact send one east to $B_{j+1}$ and two to $C_j$. |
| $C_j$ | Ignore the first contact. On every later contact send one west to $C_{j-1}$ and one to $D_j$. |
| $D_j$ | Consume each message. Count contacts as output. |

Supply $n$ at $A_0$ and a bit $e\in\{0,1\}$ at $B_0$. The $A$ counts are $(n-j)_+$ for $j\ge0$ and zero to the left. Thus the first $n$ sites of row $B$ get one each. If $e=0$, nothing reaches row $C$. If $e=1$, the $B$ chain sends two each to $C_0,\ldots,C_{n-1}$ and its eastward continuation stops at $B_n$.

The return recurrence is
$$
 c_j=2[0\le j<n]+(c_{j+1}-1)_+ .
$$
Starting from zero on the right gives $c_j=(n+1-|j|)_+$ for $j<n$ and zero for $j\ge n$. Hence
$$
 R_j(n,e)= e(n-|j|)_+,\qquad R_0(n,e)=en .
$$
These finite counts give a budget, and the recurrences on a finite active interval force equality. The circuit also finishes on arbitrary finite stocks. Each outward stream loses a message per fresh site, $B$ can extend activity at most one site beyond the last site receiving an external or $A$-row message, and each westward stream loses a message per fresh site.

There are $n(n+1)/2$ contacts on $A$, $2n+1$ on $B$ when enabled, $(n+1)^2-1$ on $C$ and $n^2$ at the sinks. In particular $C_n=0$. Ignoring this endpoint would overcount the work by one. The adjacent outlets each receive $n-1$ for $n>0$. The circuit switches the leading coefficient using a finite preload, at the price of quadratic work and traffic at other ports. It is an open circuit and gives no undecidability reduction.

## Why bounded leakage is impossible for such a switch

**Claim.** In any periodic finite-state unary network with total open responses, suppose that at fixed input $i$ the off response is bounded as $n$ varies, and the on response is at least $\alpha n-\beta$ with $\alpha>0$. The two settings can differ by arbitrary fixed finite additive stocks. Then the maximum on-state traffic among other outlets in a fixed finite neighbourhood is $\Omega(n)$.

Use the marked-edge construction of [feedback.md](feedback.md), with $q$ types, range $r$, outlet $o$, core $D$ and exterior marked predecessors $X$. Bounded off response precludes a marked path $i\to o$. Hence $i$ lies outside $D$. After preloading exterior arrivals at $D$, the only varying part of its stock is those arrivals. Finite minimization applied to the **total** core budget gives
$$
 R_0(n,1)\le L(1+\sum_{x\in X}u_x(n,1)).
$$
Each $x$ has a marked path to some $o+t$ with $0<\|t\|_\infty\le qr$. This proves a linear lower bound on the maximum over a fixed finite list, uniformly in $n$. The argument does not select a common translate for every $n$. A single translate attains this lower bound along an unbounded subsequence by pigeonhole.
