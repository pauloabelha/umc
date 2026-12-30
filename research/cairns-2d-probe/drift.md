# Directed periodic unary grids with passive prefixes

**Candidate paper theorem.** This argument is independent of both the packet result and the strip decision algorithm. No claim of priority. Five circulation lemmas, four lemmas on a projected path and three integral lemmas in [Pop.lean](Pop.lean) are checked. The decision theorem itself is a paper argument.

## Statement

At every vertex of the nearest-neighbour square grid place a deterministic unary processor with finitely many states. Each contact consumes one message, changes state and emits a finite multiset to the neighbours. Zero emission is allowed. Its table and starting state repeat under a specified full-rank lattice $\Lambda$. The input $s$ is a finite nonnegative stock. Global halting means finite total work. Set $q=[\mathbb Z^2:\Lambda]$ and use brackets for types modulo $\Lambda$.

The cumulative count $f_{xy}(n)$ sent from $x$ to $y$ starts at zero and has nonnegative ultimately periodic increments. Write $p_{xy}$ for its asymptotic slope. Let $A$ be the finite matrix with rows indexed by destinations, summing incoming slopes by source type with multiplicities. The quotient graph keeps edges of positive slope, labelled by the actual physical step even across cell seams.

Suppose this finite directed graph is strongly connected and the displacement sums of its directed cycles span the plane. Opposite directions need not be available. These conditions can be checked on simple cycles. Suppose there are periodic positive integer weights $w_x$ making **every prefix passive**,

$$
 L_x(n)=w_x n-\sum_{y\sim x}w_y f_{xy}(n)\ \ge 0\qquad(n\ge0). \tag{1}
$$

Test for weights by rational linear feasibility. Check the finite preperiod, one full period thereafter and the sign of the increment over a period, then clear denominators. Thus $w^\top A\le w^\top$ and $\rho(A)\le1$.

**Theorem.** Global halting is decidable under these hypotheses if either

1. $\rho(A)<1$, or
2. $\rho(A)=1$ and, writing $Ah=h>0$, the weighted mean displacement satisfies
   $$
     J=\sum_{x\bmod\Lambda} h_x\sum_{y\sim x}w_y\,p_{xy}(y-x)\ne 0.
   $$

At criticality $w^\top A=w^\top$ by positivity of $h$, which may be chosen rational. Dividing $J$ by $\sum_{x\bmod\Lambda}w_xh_x$ gives the stationary drift of the forward walk with transition weights $w_y p_{xy}/w_x$. The proof also works at zero drift whenever the finite procedure in Section 3 exhausts all removable circulations. It allows transient processors satisfying (1).

## 1. The small set in a finite answer

Write $F(v)_y=\sum_x f_{xy}(v_x)$. A budget satisfies $s+F(v)\le v$. Immediately before a first excess over $v$ at $y$, all receipts there are bounded by the left side and $v_y$ messages have already been consumed. Hence no excess is possible. A finite-support budget forces a finite stop. A finite complete run gives the least budget $u=s+F(u)$.

Suppose **conditionally** that a finite stop exists. Summing its equations gives
$$
 \sum_x L_x(u_x)=S,\qquad S=\sum_x w_xs_x .
$$
Thus at most $S$ sites have positive loss. Their positions are unknown. If $S=0$ return halt. Otherwise let $E$ consist of those sites and the input support. Only the bound $|E|\le S+|\operatorname{supp}s|$ is needed.

## 2. Finite circulations in a periodic phase

A removable circulation is a nonzero finite-support vector $c$ with zero loss at every vertex and $F(c)\le c$, in the periodic law without input. Weighted summation forces equality. For any two such vectors their coordinatewise minimum is a budget by monotonicity, and has zero losses since it selects a prefix at each site. It is either zero or another circulation. The same observation applies to $\min(u,c)$ if $u$ has zero loss on the support of $c$ and the laws there agree. Indeed the minimum emits only from that support and the actual production at $u$ is at most $u$.

Choose a circulation of smallest total count when one exists. Its support is connected since otherwise its components give smaller circulations. Distinct period translates are disjoint. An overlap would have a nonzero meet, hence equality by minimality and equal mass, impossible for a nonzero period of a finite nonempty support. Thus its support uses each period type at most once. Its size is at most $q$ and diameter at most $q-1$.

Enumerate connected supports of size at most $q$ modulo translation. Solve for positive counts on each by imposing zero losses and $F(c)=c$ on the support and its neighbours. These conditions are Presburger because the functions are ultimately affine on residue classes. Test existence first and minimize among affirmative cases. This finds a global minimum without assuming a height cutoff.

## 3. Changing phases without knowing the answer

In the **periodic calculation**, advance all translated copies of $c$ simultaneously. On each affected site use
$$
 f'_{xy}(n)=f_{xy}(c_x+n)-f_{xy}(c_x).
$$
The copies are disjoint. Zero loss preserves (1) because $L'_x(n)=L_x(c_x+n)-L_x(c_x)$. Slopes do not change. Repeat until no circulation remains.

**Why it ends.** If a tuple of processor states on the period cell ever repeats, let $b_a$ count the intervening advances at type $a$. Each advancing type has returned to its starting state, so its total output on each edge is $b_a$ times the slope. Adding the circulation equations in the quotient gives $Ab=b$, $b\ge0$, $b\ne0$. This excludes subcriticality. At criticality $b$ is a positive multiple of $h$. Yet in each step the weighted displacement is zero. Indeed on a finite copy sum $w_y f_{xy}(c_x)(y-x)$ over edges. The two position sums cancel by $F(c)=c$ and zero loss. One copy gives exactly the displacement per period cell, since each of its types occurs once. Adding the steps gives a positive multiple of $J$, a contradiction. There are only finitely many tuples. At zero drift use a deterministic choice and report “outside this test” on a repeat.

**Why this calculation applies to a finite answer.** Maintain an actual law agreeing with the calculated phase off $E$, its least finite odometer $u$ for the same input, and zero loss off $E$. Freeze every copy meeting $E$ and enlarge $E$ by those whole copies, making at most $(q+1)|E|$ exceptions. Advance every other copy. If such a copy meets the support of $u$, the meet argument forces $u\ge c$ there. Call these copies active. Subtract $c$ just on active copies to get $u'$. Only finitely many subtractions occur.

Write $a$ for the sum subtracted. For every $0\le z\le u'$ the old and new actual laws satisfy
$$
                  F(z+a)=F'(z)+a.
$$
This follows by the prefix identity on active copies, by zero counts on advanced inactive copies, and by identical laws elsewhere. Each active copy contributes exactly its own vector. Hence $u'=s+F'(u')$. A smaller least solution in the new network would lift to a smaller old budget by adding $a$, which is impossible. Zero loss persists off the enlarged set.

No active copy can disappear completely. If $u=c$ throughout such a copy, zeroing that copy alone would subtract its own vector from the old production and give a strictly smaller old budget. Thus every old occupied vertex is within distance $q$ of a new occupied vertex.

After $m$ steps every original occupied site is within distance $mq$ of the last support. The final error set has at most $B=(q+1)^m(S+|\operatorname{supp}s|)$ sites. These bounds are computed from the description and stock alone.

## 4. Nonzero activity forces progress or a nearby exception

Use the last **periodic** law, without the exceptional sites. For a lower bound $k$ at $x$ let $R_x(k)$ be the least $n\ge k$ with $L_x(n)=0$, failing if there is none. This is effective by ultimate periodicity of increments. In particular $R_x(0)=0$. For a pin $a$ start at $v^0=0$ and iterate
$$
 v^{j+1}_x=R_x\big(\max(\mathbf1_{x=a},F(v^j)_x)\big).
$$
Each finite step has finite support. These are nondecreasing lower bounds. A derivation up to any finite step can be replayed against the final actual solution if $a$ is occupied and all sites used (including the tested target) avoid $E$. This follows by induction from actual production being at most the counts and from zero loss. A failure in that derivation therefore forces an exception somewhere in its finite neighbourhood.

Call the pin bad if some finite step fails. Otherwise its reached set, the union of the positive supports, is infinite. If the set were finite and counts bounded the iteration would stabilize at a nonzero finite circulation. If one count grew unboundedly, every site along any positive-slope path out of it would also grow unboundedly. Quotient connectivity and a cycle of nonzero displacement give infinitely many such sites. Both cases contradict finite support. This is where one must account for transient increments.

For good pins, reaching a vertex implies reaching everything that vertex forces, and the reached vertex is good. To see this, once the bound one at that vertex is present, compare subsequent iterates with the new pin iteration, using monotonicity of production and rounding. A finite failure from the new pin would force failure from the original pin. Hence reachability of some translate defines a reflexive transitive relation on the **finite set of good types**. It is used for existence only.

Take any terminal equivalence class of this relation and choose a site $b$ of a type in it. Every reached type is in that class. Infinitely many reached sites have a common type, and that type reaches a translate of $b$. Consequently $b$ forces some $b+d$ for a nonzero period $d$. A finite witness contains a nearest-neighbour path between them, since each newly positive site other than the pin needs a positive neighbour. Repeating this path by every integer multiple of $d$ gives a doubly infinite walk in a bounded strip, all of whose types lie in the class. Negative repeats are used only as geometric translates.

**Planar step.** Walks obtained from two different terminal classes must have parallel displacement vectors. Otherwise apply an invertible real linear map sending their displacements to the two coordinate directions. In a large square the walks contain left-to-right and bottom-to-top crossings, each confined to a band away from the other two sides. Take portions between the last visit to the entry side and the first subsequent visit to the opposite side. The two crossings must intersect by planar separation. Square-grid edges can intersect only at a shared vertex or along a shared edge, so the walks share a type. That contradicts distinct classes. [A finite proof on the period cell](crossing.md) gives the same conclusion by a determinant identity.

Choose one such walk per terminal class. If there is only one class choose any one walk. Every good type forces a vertex of one of the chosen starting types and thence a nonzero translate of that vertex in a common direction. **Finding these certificates requires no test for goodness.** Enumerate a primitive integer direction $d$ and finite witnesses for each of the $q$ pin representatives. Each witness must show either a failure, or that the pin forces some $b$ and $b$ forces $b+\ell d$, where $\ell\ne0$ and $\ell d\in\Lambda$. Dovetail all finite choices. If every type is bad any direction works. The preceding existence proof guarantees success.

## 5. A computable strip, then a finite alphabet

Let $r$ bound the sup-norm radii of all witnesses about their respective starting sites, including tested sites, and the offsets from pin to $b$. A failure witness at an occupied final site $x$ places $x$ within distance $r$ of $E$. For a successful pair of witnesses, either the first encounters $E$ or it forces activity at $b$. Translate the second by successive multiples of $\ell d$. Some replay must meet $E$, otherwise finite support is impossible. Hence every final occupied site lies within $2r$ of a line through an exceptional site parallel to $d$.

Put $\pi(x)=d_1x_2-d_2x_1$ and $D=|d_1|+|d_2|$. By Section 3 every original occupied site projects into one of at most $B$ integer intervals of radius $R=D(2r+mq)$ centred on projections of final exceptions. Every originally occupied site is connected to some input by a path of occupied sites, by tracing first arrivals backwards. Each projected step has absolute value at most $D$.

Here is an explicit way to forget the unknown centres. For each centre, contract the interval of radius $R+D$ about its current image to the left endpoint, translating everything to the right of the interval left by $2(R+D)$. Each map is nondecreasing and 1-Lipschitz. When the centre covering a particular step's starting point is processed, both ends of the step are still within $R+D$ of that centre's image. Thus after all contractions the path is constant. No coordinate has moved left by more than $2B(R+D)$ and none has moved right. This gives
$$
 \min_{\operatorname{supp}s}\pi-2B(R+D)\ \le\ \pi(x)\ \le\
 \max_{\operatorname{supp}s}\pi+2B(R+D). \tag{2}
$$
The geometric implication for a covered projected path is the statement of `GridPop.strip_bound`. Producing the cover from the network is a paper argument.

For each type choose a positive-slope path to a directed cycle of nonzero transverse displacement, available by the rank assumption. Repeat it enough times that the final transverse displacement in absolute value exceeds the width of (2). The endpoint count is zero. Along each edge $x\to y$ of this path, $f_{xy}(u_x)\le u_y$ in the **original** network. Propagate a count bound backwards using $\max\{k:f_{xy}(k)\le n\}$, finite and computable for positive slope. Taking the maximum over the chosen paths gives an absolute bound for every count of a finite answer.

Since $d$ is primitive, choose an integral second basis vector with determinant one. Use the coefficient of $d$ as longitudinal coordinate and $\pi$ as transverse coordinate. The strip has finitely many sites per longitudinal position, finite jump range and periodic ordinary tables. Include zero rows just outside both sides to test all possible emissions out of the strip. Guess a finite word of bounded layer counts, padded with zero layers at both ends. Require the original equations $u=s+F(u)$ in every local window. Anchor the finite input interval in the word, keep the longitudinal residue modulo a period, and allow arbitrary finite ordinary margins. Padding by twice the longitudinal range plus one suffices to check every affected equation. All other rows see just zeros.

This is finite graph reachability on overlapping windows with an input-position flag. A passing word is a finite budget. Conversely (2) and the count bound ensure a passing word for every halt. This proves the restricted decision theorem. The bounds can be very large.

## 6. Checks on the scope

On alternating even and odd columns use initial packets of two identical messages to the paired horizontal neighbour, emitting only on every second contact. Then emit packets east+north, east+south and west+east, returning to the start. Horizontal pairs are the first removable circulations. The next phase forces east and north from every nonzero lossless prefix, so no finite circulation remains. The mean lift communicates in both dimensions and has positive eastward drift. The packet-size bound of [packets.md](packets.md) need not hold.

A second example uses even/odd horizontal pairs with two identical messages to the partner on the first packet, two east on the second, north+east on the third and south+west on the fourth. Each packet takes two contacts. Every prefix is passive. The mean graph has every direction and the drift is east at 1/4 lattice unit per contact. A single chip stops. Two chips at an even column regenerate exactly two chips two columns east after eight contacts. The first two packets pass between the partners, the next two both travel east, and the remaining sites are fresh. Repeating this finite step certifies divergence.

For a failure case, use parity of $x_1+x_2$ and emit two identical messages every second contact. The directions on even sites cycle east, west, north, south and on odd sites west, east, south, north. At every phase the first emission gives a matching of reciprocal pairs, so advancing all minimum copies four times restores the initial phase. The drift vanishes. One chip stops. Two at one site move forever as a pair under the schedule that processes both before moving on. Thus the input matters and this particular phase loop cannot by itself decide it.

For an ordinary sandpile in contact coordinates, $f_{xy}(n)=\lfloor(n+b_x)/4\rfloor$. Equal weights are forced up to scale on a periodic cell. If $b_x>0$, the first packet consumes only $4-b_x$ new contacts and emits four. It violates (1). This is the main restriction on using the theorem for loaded backgrounds.
