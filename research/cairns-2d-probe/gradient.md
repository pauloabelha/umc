# What translation comparison proves in the plane

## The critical estimate

Group the supplied period cell into types $a$. Write $z=(i,a)$, $i\in\mathbb Z^2$, and let $z+t$ shift the **cell**, not the type. Assume the positive-mean graph on the lift is strongly connected. This is stronger than irreducibility of the quotient. Assume each cumulative output has periodic increments from zero. Define
$$
 G(u)=s+F(u),\qquad (Pu)_{i,a}=\sum_{b,d}(P_d)_{ab}u_{i-d,b},\qquad A=\sum_dP_d .
$$
Here $s$ is finite and nonnegative. Let $F_0$ be the ordinary periodic production without supply. One can allow finitely many edited rows in $F$ retaining exactly the same slopes by source, destination and displacement, with periodic remainders from zero. Let $S$ include every edited destination row and the support of $s$. Choose a computable $C$ bounding $|G(v)-Pv|$ in every coordinate by adding the supply maximum and the absolute remainder bounds from the tables.

At $\rho(A)=1$ choose an integral positive $Ah=h$ with entries divisible by all corresponding periods. Write $T_t v(z)=v(z+t)$ and $Hv=v+h$ with $h$ extended periodically. Then
$$
 F_0T_t=T_tF_0,\qquad F_0H=HF_0,\qquad F_0(kh)=kh.
$$
For a finite stop let $u$ be the least budget, so $G(u)=u$. If $G(v)\le v$ off a set $E$ and $u\le v$ on $E$, then $\min(u,v)$ is a budget. This proves $u\le v$ by leastness.

With $S$ nonempty put $c=\lceil\max_{z\in S}u_z/h_z\rceil$. Comparison with $ch$ gives $u\le ch$. For empty $S$, $u=0$. Write $b_z=c-u_z/h_z\ge0$ and $W_{zy}=P_{zy}h_y/h_z$. Its rows sum to one. Some $z_*\in S$ has $b_{z_*}<1$. Since $|u-Pu|\le C$,
$$
 b_y\le\frac{b_z+C/h_z}{W_{zy}}\qquad(W_{zy}>0).
$$
For each candidate $z_*$ and each point of $S$ and its four unit cell translates, choose a directed positive path **from that point to $z_*$**. Starting with one at $z_*$ propagate bounds backwards. The ceiling of their maximum, including intermediate bounds, is an effective $K$. It can be enormous.

For $t$ any signed coordinate unit, set $v=T_tu+Kh$. Off $S\cup(S-t)$, $G(v)=v$ by commutation. On that union $z+t$ belongs to $S$ or $S+t$, so $v_z\ge ch_z\ge u_z$. Comparing in both directions gives the exact attempted estimate
$$
 |u_{(i_1+1,i_2),a}-u_{(i_1,i_2),a}|\le Kh_a,\qquad
 |u_{(i_1,i_2+1),a}-u_{(i_1,i_2),a}|\le Kh_a.
$$
The comparison works in every dimension under the lift hypothesis. A disconnected lift cannot use a path that does not exist. If all displacements lie in a proper sublattice, compare within connected classes only when the requisite paths are available. For successive components, recompute $S,C,K$ after substituting earlier finite traffic. No uniformity over edits is claimed.

## The exact failure of the strip algorithm

The bounded residue part of [the strip proof](../one-wire-three-marbles/One-Wire-Three-Marbles.tex) survives. The gradient bounds give
$$
 |(I-A)u_i|\le C\mathbf1 + K\sum_d\|d\|_1 P_dh .
$$
Subtract $k_i h$ with $k_i=\lfloor u_{i,a}/h_a\rfloor$ for a fixed type $a$. Since $I-A$ has kernel spanned by $h$, adjoining the reference coordinate gives full column rank and bounds all residues. Also $|k_{i+e}-k_i|\le K$. In one dimension a window contains only boundedly many relative heights. In two dimensions an entire transverse cut can have arbitrarily many heights, and even their differences from one reference have no bound supplied by the estimate. A bounded alphabet of residues and increments still requires an unbounded word on the cut.

**Concrete antichain.** On the homogeneous square grid emit one to each neighbour every fifth contact. Put five messages at $(0,0)$ and $(0,j)$, $j\ge3$. These two sites each emit exactly once. Every other site receives at most one. On the column $x=1$ the positive counts are two ones at separation $j$. No two distinct such columns dominate one another coordinatewise even after arbitrary translation along the cut. A bounded number of nonzero entries is insufficient for the proposed Dickson argument. This is an antichain across inputs, not evidence of undecidability or proof that one fixed input generates an antichain. A different encoding could retain or summarize the separation.

The logarithm in [One Pin](../one-pin/One-Pin.tex) concerns the amount absorbed at a pin as its prescribed value increases. It neither contradicts the gradient bound nor supplies a bound on the transverse cut. A quadratic upper barrier requires a suitable local slack inequality. It is unavailable uniformly over phases and does not address directed circulation.

## Away from criticality

For an irreducible finite mean matrix, define $m_a=\max_i u_{i,a}$ conditionally on a finite stop. The following arguments allow bounded transient remainders.

* For $\rho<1$, $m\le Am+C\mathbf1$, hence $m\le(I-A)^{-1}C\mathbf1$. The upper estimate also holds for each finite legal prefix by the receipt bound.
* For $\rho>1$, let $R$ bound the absolute cell jump in either coordinate. For each $a$ find $t$ with $(A^t)_{aa}>(2Rt+1)^2$. A positive Perron vector forces some entry in row $a$ to grow exponentially along a choice of columns. Append one of finitely many fixed positive paths returning to $a$. The possible lengths and multipliers of the appendages are bounded, so a rational search succeeds. Some spatial coefficient of $P^t$ on type $a$ then exceeds one, say $\lambda$. Iterating $u\ge Pu-C\mathbf1$ gives $u\ge P^t u-C_t\mathbf1$ with computable $C_t$. Apply it at the displaced target of a maximizing site to obtain $m_a\le C_t/(\lambda-1)$. Exceeding this bound in a legal prefix certifies divergence.

Even absolutely bounded counts can extend to infinitely many sites. Sending one message to each neighbour every $d$ contacts has radius $4/d$. Starting at residue zero, one chip dies for $d=3,4,5$. Starting at residue $d-1$ it activates an infinite eastward ray. At $d=5$ a first wave reaches every site and no site can emit twice, since four receipts after the first emission are insufficient. The same opposite outcomes hold at critical **nonzero drift** with packet east twice, west once, north once, south once, every five contacts. Thus a radius or drift alone does not determine the outcome. The examples do not disprove existence of a decision algorithm.

Two positive routes are [a passive-prefix reduction to a strip](drift.md) and [a binary-wave decision for certain packet grids](packets.md). Neither relies on treating bounded pointwise work as bounded total work.
