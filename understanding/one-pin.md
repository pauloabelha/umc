# One Pin — study checkpoint

Purpose: develop the classical abelian sandpile from local rules, then understand the statements and proofs of One Pin. This is a pedagogical checkpoint, not a proof or an assertion of novelty.

## 1. Concepts reached

- The board is the integer lattice Z². Each site p=(x,y) has four orthogonal neighbours, not the diagonal neighbours.
- A site with at least four grains may topple: it loses four grains and each neighbour receives one.
- On a uniform initial background with an extra grain at the origin, the rule and initial state are invariant under quarter turns and reflections. Equal Manhattan distance does not imply identical evolution: (2,0) and (1,1) receive one and two grains respectively from the first ring when it topples.
- Individual intermediate states depend on the legal order of topplings. For a stabilizable configuration, complete legal stabilization has order-independent final heights and toppling counts (the abelian property). Two adjacent sites holding four grains each illustrate commuting topplings; this example is not the full proof.
- Height and odometer are distinct: height is the net retained grains, while the odometer counts topplings.

## 2. Exact local bookkeeping

Let h_t(p) be the number of grains at site p after t synchronous rounds. Let u_t(p) count how many times p has toppled through those rounds, with u_0(p)=0. Define s_t(p)=1 if h_t(p)≥4, otherwise 0; an unstable site topples once per synchronous round.

    h_{t+1}(p) = h_t(p) - 4 s_t(p) + Σ_{q~p} s_t(q)
    u_{t+1}(p) = u_t(p) + s_t(p)

Summing the first equation from time zero gives

    h_t(p) = h_0(p) + Σ_{q~p} u_t(q) - 4 u_t(p).

The last two terms form the discrete graph Laplacian of u_t (using the neighbours-minus-degree convention). This identity also holds for any legal finite sequence when t indexes its individual events and u_t counts its topplings.

## 3. Where to resume

The immediate question is how the recursion unfolds. At time t, h_t(p) depends only on the initial heights in the finite Manhattan ball of radius t around p: each backward step looks at p and its four neighbours at the previous round. The base case is h_0. Prove this by induction, then distinguish computing any finite-time height from deciding whether the evolution will ever stabilize. No assumption that identical distances give identical heights.

Next lesson: give a concrete finite cascade example and derive the order-independent final odometer u for a stabilizable instance. Then distinguish stabilization from indefinite propagation, introduce the exact setup of One Pin (including what "pinned" means in the paper), and only then discuss the function of the initial added grain count measured at a fixed site, definability and the asymptotic claim. Read the manuscript and its cited sources for those precise statements before proving them.

## 4. Teaching protocol

One concept per step. Define every variable before using a formula. Invite structural predictions rather than routine arithmetic. Offer a small counterexample to a too-strong conjecture; refine it and continue. Do not conflate a worked example with a general proof. Stop at each conceptual boundary and check that the distinction makes sense before adding the next definition.
