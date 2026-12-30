# Global halting for directed periodic packet processors

**Paper proof.** The only imported planar facts are the two graph lemmas specified below. No Lean verification or priority claim.

## Theorem

On the nearest-neighbour square grid give each site $x$ a period $d_x\ge1$, an initial residue $0\le r_x<d_x$ and nonnegative integer output weights $b_{xy}$ to its four neighbours. An arrival increments the residue modulo $d_x$. On a wrap the site sends $b_{xy}$ messages to each $y$. These are recurrent unary processors. All data are periodic under a given full-rank lattice $\Lambda$. The only perturbation is a finite nonnegative stock $s$.

Write $[y]$ for the period class of $y$. Define the finite nonnegative matrix
\[
 Q_{[y],a}=\frac1{d_y}\sum_{x\sim y,\ [x]=a} b_{xy}.
\]
Retain physical multiplicities even for a quotient with one vertex. Suppose
\[
 \sum_{x\sim y} b_{xy}\le d_y\quad\text{for every }y,
 \qquad \rho(Q)<1.
\]
**It is decidable whether the entire execution uses finitely many contacts.** There is no bound on the supplied stock. The assumptions are testable. Under the row condition, $\rho(Q)<1$ precisely when every row can reach a deficient row along positive matrix entries. Indeed a closed stochastic class gives eigenvalue one, while otherwise a common finite power loses a positive amount from every row sum.

## The two finite certificates

After $n$ contacts, $x$ has sent $\lfloor(r_x+n)/d_x\rfloor$ packets, with one packet meaning the entire fixed output vector. Equivalently, add the stock to the residues and fire a packet whenever the local load is at least $d_x$, subtracting $d_x$. A finite complete packet history and a finite complete contact history exist together. One may postpone consuming arrivals, or consume all pending arrivals and record each wrap. To implement a chosen packet firing, consume just enough queued arrivals to wrap. At a stable stop, consume all residual arrivals without a wrap.

A finite complete firing vector bounds every legal firing prefix. At a first attempted excess at $y$ all predecessor counts are bounded by their totals in the complete vector, and $y$ has already spent its own total. Thus it cannot fire. Conversely, a bound on total firings bounds total messages since the stock and the largest packet are finite. This justifies using a single deterministic simulation to certify a finite stop.

Let $B(P)$ be the least binary closure of a finite set $P$ under the **original** periodic rule
\[
 y\ \text{enters if}\quad r_y+\sum_{x\sim y,\ x\text{ entered}}b_{xy}\ge d_y .
\]
Every site in $B(P)$ must fire in any complete history once $P$ has fired. Otherwise the first omitted binary addition would violate final stability. In parallel with the stop search, enumerate finite legal prefixes and nonempty finite subsets $P$ of their fired sites, nonzero periods $t\in\Lambda$, and finite binary derivations of $P+t\subseteq B(P)$. Such a certificate rules out a finite stop, since monotonicity and translation give $P+nt\subseteq B(P)$ for every $n\ge0$.

## Why a divergent run supplies a certificate

For any finite firing prefix let $m_a$ be the largest number of firings at a single site of type $a$. Counting receipts gives
\[
 m\le c+Qm,\qquad
 c_{[y]}=(r_y+\max_{z:[z]=[y]} s_z)/d_y,\qquad
 m\le (I-Q)^{-1}c.
\]
The inverse is the convergent nonnegative geometric series. This bounds every site's count uniformly over prefixes, without bounding the support.

For the proof only, insert the finitely many external messages one at a time, stabilizing between insertions. Every such partial history is legal with all stock present. If one insertion triggers its site, let that site emit once and freeze further emissions there while relaxing all other sites. Call this a wave. No other site can fire twice in the wave. At a first repeat it began with at most $d_y-1$ and received at most $d_y$ by the incoming bound. If the wave finishes, release the source and repeat if needed. The count bound at the insertion site permits only finitely many such waves for each insertion. Therefore, in the absence of a finite stop there is a first infinite wave, after a finite prehistory.

Include in $S$ the wave source and every site firing in that wave whose starting residue differs from its original residue. Only finitely many such sites exist. They all fire by some finite stage of the actual execution. Every other firing in the wave follows the original binary rule from earlier wave firings, since no sender fires twice. Thus $B(S)$ is infinite. We need no algorithm for locating the exceptional sites in advance.

The lemma below gives $P\subseteq B(S)$ reproducing a translate. All of $P$ can be made to fire in a finite prefix. Start when all sites of $S$ have fired, then follow the finite derivation of $P$ from $S$, skipping sites already fired. A new site has never spent a packet and has enough receipts. This proves completeness of the parallel searches. In particular the translation argument never repeats the altered phases of a later wave.

## Planar lemma for binary growth

For any periodic monotone nearest-neighbour binary rule with no spontaneous activation, every infinite closure $A=B(S)$ of a finite seed contains a nonempty finite $P$ with $P+t\subseteq B(P)$ for some nonzero period $t$.

We adapt [Lupercio, v1, §4, Proposition 4.5 and Corollary 4.6, pp. 18–20](https://arxiv.cnoctave.top/pdf/2612.09288#page=18). That proposition is stated for ordinary sandpile thresholds. The generalization uses only monotonicity and the following two purely geometric lemmas in the same [full text](https://arxiv.cnoctave.top/pdf/2612.09288#page=14), also identified by [arXiv:2612.09288](https://arxiv.org/abs/2612.09288).

* Lemma 4.1 gives uniformly bounded ambient bag diameter for finite lattice graphs whose simple cycles enclose no closed square of a fixed integer radius with lattice centre.
* Lemma 4.4 applied to a finite induced exhaustion then gives a locally finite chordal completion with bounded edge lengths. In a rooted component, the neighbours inside the radius-$i$ intrinsic ball of any complementary component form a nonempty clique in layer $i$.

Use the induced **undirected** nearest-neighbour graph on $A$ even when transmissions are directed. Every occupied component contains a seed, by following earlier activations. Across any cut, a seed-free region can replay all its activations if its occupied exterior neighbours are supplied as seeds. This follows by induction on activation time.

**Large circuits.** Call a finite set a fort if its complement is closed. Its sites cannot enter from seeds disjoint from it. Let $J$ be the union of all finite forts. Choose one witnessing fort at a representative of each period class in $J$. Their translates show that $A\cap J$ is finite. Every lattice site inside an occupied simple circuit and outside $J$ must be occupied. Otherwise its vacant component is finite by planarity, and every neighbour just outside that component is occupied. Since $A$ is closed, the component itself is a fort.

If occupied circuits enclose arbitrarily large squares, take a square with $S\cup(A\cap J)$ strictly inside and set $P$ to its occupied boundary sites. Then $P$ is nonempty and generates the exterior part of $A$ by replay. An enclosed square large enough contains a nonzero period translate $P+t$ disjoint from the cut square, because the lattice of periods has full rank. All those translated sites lie outside $J$, hence are occupied. Replay gives $P+t\subseteq B(P)$.

**Bounded circuit inradius.** Otherwise apply the two geometric lemmas to the occupied graph. Choose an infinite completed component and a root in it. There is a nested sequence $Y_i$ of infinite components outside successive intrinsic balls, for example along a geodesic ray. Beyond all seed distances, the separator clique $P_i$ of $Y_i$ generates $Y_i$ by replay, since it contains every occupied exterior lattice neighbour. The cliques have uniformly bounded ambient diameter, hence only finitely many shapes modulo $\Lambda$. Some $i<j$ have $P_j=P_i+t$. The layers are disjoint, so $t\ne0$. Every vertex of $P_j$ touches $Y_j\subseteq Y_i$ and is outside the earlier ball, hence belongs to $Y_i$. This proves reproduction.

## Stress cases and limit

* With $d=5$, unit packets to all neighbours and $r=4$, one message fires the entire plane, although $\rho=4/5$. With $r=0$ the same supply stops immediately. Subcriticality alone controls counts, not propagation.
* With $d=6$, east weight two and all other weights one, $r=5$ also gives an infinite one-message avalanche. The mean displacement is nonzero and $\rho=5/6$.
* On a $5$-by-$5$ periodic cell put $(d,r)=(4,3)$ at the centre, $(5,4)$ at its four neighbours and $(5,0)$ elsewhere. Send one to each neighbour on a wrap. From one central input the centre fires twice and the neighbours once each. The second wave stops at the centre. This example needs the distinction between a single wave and an entire avalanche.

At criticality the pointwise bound disappears. The proof still detects an infinite wave after a finite prehistory. It does not exclude infinitely many finite waves. If the incoming bound fails, a single wave can already carry several activations at one site, and the binary circuit argument no longer applies. General recurrent unary processors may also change output direction between consecutive arrivals.

## Two extensions of the argument

**Critical directed case.** Keep the fixed packet and incoming assumptions, but drop $\rho(Q)<1$. Suppose that for each supplied site $s$ some site $z$ has a directed path to $s$ but is unreachable from $s$, using positive weights. This suffices for the same decision. A checkable special case is an integer linear coordinate nondecreasing along all edges, with a strictly lower ancestor for each supplied site. More generally, reachability between specified vertices is decidable. Label the finite quotient edges by physical unit steps. The regular language of walks between the two residues has effectively semilinear displacement set, by taking unions, Minkowski sums and stars along a regular expression. For the star of a finite union of linear sets, choose the subset of terms used, take their base vectors once, then allow arbitrary additional copies of those bases and their periods. Check membership of the target displacement. Enumeration of ancestors suffices on the stated promise.

Start one insertion at $s$ in a stable state. In any finite prefix let $m_x$ count packets emitted since the insertion and $M=\max_x m_x$. For $M>0$ the first site to attain $M$ must be $s$. Every other site previously received at most $(M-1)d_x$ and began with at most $d_x-1$. For any positive edge $y\to x$, counting receipts, including at most one external chip, gives
\[
 b_{yx}(M-m_y)\le d_x(M-m_x)+d_x.
\]
Start with deficit zero at $s$ and propagate this bound backwards along the chosen path from $z$. No activity can reach $z$ in this insertion, so the last deficit equals $M$. This gives an effective uniform bound on return waves at $s$. The binary certificate proof now applies unchanged. For example, send one packet component each east, west and north at period three. Horizontal feedback is allowed and $\rho(Q)=1$. Nonzero drift by itself does not imply the ancestor hypothesis.

**Variable packets.** Alternatively allow arbitrary finite unary processors. Let $b_{xy}(k)$ be the output to $y$ on the $k$-th nonempty emission at $x$, and $d_x(k)$ the number of contacts from the previous emission to that emission, counting from launch for $k=1$. Missing emissions impose no gap test. These data are finite or ultimately periodic. Require
\[
 \sum_{x\sim y}\max_k b_{xy}(k)\le d_y(j)
 \quad\text{for every existing }j\ge2,
\]
with empty maximum zero. Also require the spectral radius of the quotient matrix of mean outputs **per contact** to be below one. The previous fixed packet theorem is included: its per-contact matrix is similar to $Q$ by conjugation with the diagonal of periods.

The contact count in any prefix has a uniform bound as before. Each cumulative output to a neighbour is at most its mean times the number of contacts plus a computable constant, by eventual periodicity. Take maxima by residue and apply the same nonnegative inverse to the stock and summed constants.

Start each wave with one emission at the insertion site and hold that site thereafter. No site can emit twice before release. Even the total possible receipts through its proposed second emission are bounded by the gap after the first, and at least one receipt was needed to trigger the first. Finitely many emissions generate finitely many contacts. Hence in a divergent execution some wave has infinitely many emitting sites.

Use the binary rule with the original first gaps and first output vectors, disabling sites with no emissions. In the first infinite wave, put in $S$ the wave source and all sites that emit in that wave and lie at distance at most one from a site touched before the wave. This finite enlargement accounts for changed output vectors as well as changed gaps. At any emitting site outside $S$, its original first gap and all its senders' original first vectors apply. Replay therefore places the entire emitting set inside $B(S)$. A reached translating binary seed is sound because its members have already made their original first emissions and subsequent contacts cannot retract them.
