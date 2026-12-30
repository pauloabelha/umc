# A finite certificate for the planar step

This gives an alternative proof of the direction claim in [drift.md](drift.md), Section 4. It needs neither an infinite-path intersection algorithm nor an assumption that a walk is simple. It uses the **site** as the interface. Two independent channels at a crossing would invalidate the inference about terminal classes.

Let $T=\mathbb Z^2/\Lambda$ be the finite set of period types, $e=(1,0)$ and $n=(0,1)$. Keep parallel edges and loops with their original directions, even when a cell has width one or two. Two finite nearest-neighbour walks whose endpoints differ by period vectors descend to closed walks $P,Q$ in $T$. We show

$$
 P,Q\ \text{have disjoint vertex sets in }T
 \quad\Longrightarrow\quad
 \det(d_P,d_Q)=0
$$

where the $d$'s are the displacements of their lifts. Intersection of types suffices. Vertices in two different terminal classes of the forcing relation cannot have the same type.

## Calculation

Write $H(x),V(x)$ for signed traversal counts of $P$ on the edges based at $x$ pointing east and north. A west step subtracts one at its western endpoint. A south step subtracts one at its southern endpoint. Use $h,v$ for $Q$. Then

$$
 H(x)-H(x-e)+V(x)-V(x-n)=0,\qquad d_P=(\sum H,\sum V),
$$

and likewise for $Q$. For each $t\in T$ define

$$
 I(t)=\sum_{x\in T}\big[h(x)V(x+t-n)-v(x)H(x+t-e)\big].
$$

At $t=0$ every product compares two edges incident to $x$. Thus disjoint vertex sets imply $I(0)=0$.

For any function $g:T\to\mathbb Z$, closure of $Q$ gives the telescoping identity

$$
 \sum_x h(x)(g(x+e)-g(x))+v(x)(g(x+n)-g(x))=0 .
$$

Indeed, reindex each forward term by the corresponding translation. Now take $g(x)=V(x+t-n)$. Its north difference equals $-H(x+t)+H(x+t-e)$ by closure of $P$. The left side becomes $I(t+e)-I(t)$. For $g(x)=-H(x+t-e)$ the east difference equals $V(x+t)-V(x+t-n)$, giving $I(t+n)-I(t)$. Hence $I$ is constant, since the two unit steps generate $T$. Summing over translations gives

$$
 |T|I(0)=(\sum h)(\sum V)-(\sum v)(\sum H)=-\det(d_P,d_Q).
$$

This proves the claim. The determinant is computed on physical displacements, never on coordinate representatives reduced modulo the period.

## What the calculation buys

A finite witness forcing $b$ to activate $b+d$ gives a path in a single terminal class. Pick one per class. Pairwise zero determinants give a common line, since all these displacements are nonzero. No search for a uniform diameter of infinite paths is needed. The first proof uses plane separation. This second proof uses only sums, reindexing, incidence and the finite quotient.

The theorem `GridPop.crossing` in [Pop.lean](Pop.lean) checks the implication from balance, a closed additive integral, the period-cell laws and $I(0)=0$ to zero determinant. The construction of those data from grid walks is outside the Lean proof.

The executable test enumerates closed words of length at most four on four rectangular tori, keeps winding witnesses in both orientations, compares all ordered nonzero-winding pairs, and checks the signed count at every translation. It is a regression for signs, seams, loops and coincidences. The proof above also works on oblique period lattices.
