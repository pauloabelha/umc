import WordEndpoint

/-!
# Forward reduction to directed Minimum Label Cut

The product monitors the ordinary traversal and a deterministic strict
language at the same time. Failure is one terminal vertex. Only genuine
interruption transitions carry labels; strict transitions are free.
A graph edge exists independently of the chosen mask.
-/
namespace PriorArt.LabelCutForward
open SelectiveResidual
variable {State Label Entry Vertex : Type}

/-- Ordinary store and strict store, or a single rejecting sink. -/
abbrev Node (State : Type) := Option (State × State)

def start (s : State) : Node State := some (s,s)

def Functional (strict : State → Label → State → Prop) : Prop :=
  ∀ s a t u, strict s a t → strict s a u → t = u

noncomputable def next (strict : State → Label → State → Prop) (s : State) (a : Label) :
    Option State := by
  classical
  exact if h : ∃ t, strict s a t then some (Classical.choose h) else none

theorem next_iff {strict : State → Label → State → Prop} (funct : Functional strict)
    (s : State) (a : Label) (t : State) : next strict s a = some t ↔ strict s a t := by
  classical
  unfold next
  split
  · rename_i h
    constructor
    · intro eq
      rw [← Option.some.inj eq]
      exact Classical.choose_spec h
    · intro st
      exact congrArg some (funct _ _ _ _ (Classical.choose_spec h) st)
  · rename_i h
    simp only [reduceCtorEq, false_iff]
    exact fun st => h ⟨t,st⟩

theorem next_none_iff (strict : State → Label → State → Prop)
    (s : State) (a : Label) : next strict s a = none ↔ ∀ t, ¬ strict s a t := by
  classical
  unfold next
  split
  · rename_i h
    simp only [Option.some_ne_none, false_iff]
    intro all
    obtain ⟨t,ht⟩ := h
    exact all t ht
  · rename_i h
    exact ⟨fun _ t ht => h ⟨t,ht⟩,fun _ => rfl⟩

/-- A strict edge is always free, an interruption edge is tagged by its
    physical destination entry. Neither option is selected by the mask. -/
def localEdge (strict : State → Label → State → Prop)
    (extra : Entry → State → Label → State → Prop) (q : Option Entry)
    (s : State) (a : Label) (t : State) : Prop :=
  match q with
  | none => strict s a t
  | some j => extra j s a t

def openLabel (protect : Entry → Bool) : Option Entry → Prop
  | none => True
  | some j => protect j = false

noncomputable def destination (strict : State → Label → State → Prop) (r : State)
    (a : Label) (t : State) : Node State :=
  (next strict r a).map (fun r' => (t,r'))

def edge (strict : State → Label → State → Prop)
    (extra : Entry → State → Label → State → Prop) :
    Node State → Option Entry → Node State → Prop
  | none, _, _ => False
  | some (s,r), tag, v =>
    ∃ a t, localEdge strict extra tag s a t ∧ destination strict r a t = v

def permitted (e : Vertex → Option Entry → Vertex → Prop)
    (protect : Entry → Bool) : Vertex → Vertex → Prop :=
  fun u v => ∃ tag, e u tag v ∧ openLabel protect tag

/-- Finite reachability (allows paths of length zero). -/
inductive Walk (e : Vertex → Vertex → Prop) : Vertex → Nat → Vertex → Prop where
  | nil (u) : Walk e u 0 u
  | cons (head : e u v) (tail : Walk e v n w) : Walk e u (n+1) w

def Reach (e : Vertex → Vertex → Prop) (u v : Vertex) : Prop :=
  ∃ n, Walk e u n v

theorem walk_append {e : Vertex → Vertex → Prop} {u v w : Vertex} {n m : Nat}
    (p : Walk e u n v) (q : Walk e v m w) : Walk e u (n+m) w := by
  induction p with
  | nil => simpa using q
  | cons h t ih =>
    simpa only [Nat.add_assoc,Nat.add_comm,Nat.add_left_comm] using Walk.cons h (ih q)

theorem reach_append {e : Vertex → Vertex → Prop} {u v w : Vertex}
    (p : Reach e u v) (q : Reach e v w) : Reach e u w := by
  obtain ⟨n,p⟩ := p
  obtain ⟨m,q⟩ := q
  exact ⟨n+m,walk_append p q⟩

theorem permitted_local_iff (strict : State → Label → State → Prop)
    (extra : Entry → State → Label → State → Prop) (protect : Entry → Bool)
    (s : State) (a : Label) (t : State) :
    (∃ tag, localEdge strict extra tag s a t ∧ openLabel protect tag) ↔
      WithExtra strict extra protect s a t := by
  constructor
  · rintro ⟨tag,st,ok⟩
    cases tag with
    | none => exact Or.inl st
    | some j => exact Or.inr ⟨j,ok,st⟩
  · rintro (st | ⟨j,p,st⟩)
    · exact ⟨none,st,trivial⟩
    · exact ⟨some j,st,p⟩

/-- Failure of a product path implies an ordinary word rejected by strict,
    with exactly one visible letter per edge. -/
theorem walk_bad {strict : State → Label → State → Prop}
    {extra : Entry → State → Label → State → Prop} (funct : Functional strict)
    (protect : Entry → Bool) {n : Nat} {u : Node State}
    {w : Node State} (p : Walk (permitted (edge strict extra) protect) u n w) :
    w = none → ∀ s r, u = some (s,r) →
      ∃ h, h.length = n ∧ Legal (WithExtra strict extra protect) s h ∧ ¬ Legal strict r h := by
  induction p with
  | nil => intro eqw s r eq; rw [eqw] at eq; contradiction
  | @cons u v w n head tail ih =>
    intro eqw s r eq
    subst u
    obtain ⟨tag,⟨a,t,st,dest⟩,ok⟩ := head
    have ordinary := (permitted_local_iff strict extra protect s a t).mp ⟨tag,st,ok⟩
    cases hn : next strict r a with
    | none =>
      have vn : v = none := by simpa [destination,hn] using dest.symm
      subst v
      cases tail with
      | nil =>
        refine ⟨[a],rfl,⟨t,ordinary,trivial⟩,?_⟩
        rintro ⟨u,st,_⟩
        exact (next_none_iff strict r a).mp hn u st
      | cons h _ =>
        obtain ⟨tag,h,_⟩ := h
        rw [vn] at h
        exact False.elim h
    | some r' =>
      have vn : v = some (t,r') := by simpa [destination,hn] using dest.symm
      obtain ⟨h,hl,ho,hb⟩ := ih eqw t r' vn
      refine ⟨a::h,by simp [hl],⟨t,ordinary,ho⟩,?_⟩
      rintro ⟨x,hs,ht⟩
      have eq := funct r a x r' hs ((next_iff funct r a r').mp hn)
      exact hb (eq ▸ ht)

/-- Every rejected ordinary word contains a finite bad prefix that reaches
    the product sink, with no more edges than letters. -/
theorem bad_walk {strict : State → Label → State → Prop}
    {extra : Entry → State → Label → State → Prop} (funct : Functional strict)
    (protect : Entry → Bool) (s r : State) (h : List Label)
    (ho : Legal (WithExtra strict extra protect) s h) (hb : ¬ Legal strict r h) :
    ∃ n, n ≤ h.length ∧ Walk (permitted (edge strict extra) protect) (some (s,r)) n none := by
  induction h generalizing s r with
  | nil => exact (hb trivial).elim
  | cons a h ih =>
    obtain ⟨t,st,rest⟩ := ho
    obtain ⟨tag,hop,ok⟩ := (permitted_local_iff strict extra protect s a t).mpr st
    cases hn : next strict r a with
    | none =>
      refine ⟨1,by simp, .cons ?_ (.nil none)⟩
      exact ⟨tag,⟨a,t,hop,by simp [destination,hn]⟩,ok⟩
    | some r' =>
      have badTail : ¬ Legal strict r' h := fun hh => hb ⟨r',(next_iff funct r a r').mp hn,hh⟩
      obtain ⟨n,bound,tail⟩ := ih t r' rest badTail
      refine ⟨n+1,by simp; omega,.cons ?_ tail⟩
      exact ⟨tag,⟨a,t,hop,by simp [destination,hn]⟩,ok⟩

theorem safe_iff_disconnect {strict : State → Label → State → Prop}
    {extra : Entry → State → Label → State → Prop} (funct : Functional strict)
    (protect : Entry → Bool) (s : State) :
    (∀ h, Legal (WithExtra strict extra protect) s h ↔ Legal strict s h) ↔
      ¬ Reach (permitted (edge strict extra) protect) (start s) none := by
  classical
  constructor
  · intro safe ⟨n,path⟩
    obtain ⟨h,_,ho,hb⟩ := walk_bad funct protect path rfl s s rfl
    exact hb ((safe h).mp ho)
  · intro cut h
    constructor
    · intro ho
      by_cases hb : Legal strict s h
      · exact hb
      · obtain ⟨n,_,path⟩ := bad_walk funct protect s s h ho hb
        exact (cut ⟨n,path⟩).elim
    · exact legal_mono (fun _ _ _ st => Or.inl st) _ _


section Compression
variable (e : Vertex → Option Entry → Vertex → Prop)

def free (u v : Vertex) : Prop := Reach (fun u v => e u none v) u v

/-- Ordinary directed labelled graph: every compressed edge has exactly
    one colour. Its pre- and post-paths contain only free edges. -/
def compressed (u : Vertex) (j : Entry) (v : Vertex) : Prop :=
  ∃ x y, free e u x ∧ e x (some j) y ∧ free e y v

def cutEdge (protect : Entry → Bool) (u v : Vertex) : Prop :=
  ∃ j, compressed e u j v ∧ protect j = false

theorem walk_mono {r q : Vertex → Vertex → Prop} (inc : ∀ u v, r u v → q u v)
    {u v : Vertex} {n : Nat} (p : Walk r u n v) : Walk q u n v := by
  induction p with
  | nil => exact .nil _
  | cons h _ ih => exact .cons (inc _ _ h) ih

theorem reach_mono {r q : Vertex → Vertex → Prop} (inc : ∀ u v, r u v → q u v)
    {u v : Vertex} (p : Reach r u v) : Reach q u v := by
  obtain ⟨n,p⟩ := p
  refine ⟨n,?_⟩
  induction p with
  | nil => exact .nil _
  | cons h _ ih => exact .cons (inc _ _ h) ih

theorem compression_expands (protect : Entry → Bool) {u v : Vertex}
    (h : Reach (cutEdge e protect) u v) : Reach (permitted e protect) u v := by
  obtain ⟨n,h⟩ := h
  induction h with
  | nil => exact ⟨0,.nil _⟩
  | cons head _ ih =>
    obtain ⟨j,⟨x,y,pre,central,post⟩,ok⟩ := head
    have f : ∀ u v, e u none v → permitted e protect u v := fun _ _ p => ⟨none,p,trivial⟩
    exact reach_append (reach_mono f pre)
      (reach_append ⟨1,.cons ⟨some j,central,ok⟩ (.nil _)⟩
        (reach_append (reach_mono f post) ih))

/-- Zero labelled edges is the free-only case; otherwise the path can be
    compressed, preserving every remaining colour and its order. -/
theorem compression_contracts (protect : Entry → Bool) {u v : Vertex}
    (h : Reach (permitted e protect) u v) :
    free e u v ∨ Reach (cutEdge e protect) u v := by
  obtain ⟨n,h⟩ := h
  induction h with
  | nil => exact Or.inl ⟨0,.nil _⟩
  | @cons u v n w head tail ih =>
    obtain ⟨tag,he,ok⟩ := head
    cases tag with
    | none =>
      have pre : free e u v := ⟨1,.cons he (.nil _)⟩
      rcases ih with f | ⟨k,walk⟩
      · exact Or.inl (reach_append pre f)
      · cases walk with
        | nil => exact Or.inl pre
        | cons first rest =>
          obtain ⟨j,⟨x,y,before,central,after⟩,unblocked⟩ := first
          exact Or.inr ⟨_,.cons ⟨j,⟨x,y,reach_append pre before,central,after⟩,unblocked⟩ rest⟩
    | some j =>
      rcases ih with f | path
      · exact Or.inr ⟨1,.cons ⟨j,⟨u,v,⟨0,.nil _⟩,he,f⟩,ok⟩ (.nil _)⟩
      · exact Or.inr (reach_append ⟨1,.cons ⟨j,⟨u,v,⟨0,.nil _⟩,he,⟨0,.nil _⟩⟩,ok⟩ (.nil _)⟩ path)

theorem compression_iff (protect : Entry → Bool) {u v : Vertex}
    (noFree : ¬ free e u v) :
    Reach (permitted e protect) u v ↔ Reach (cutEdge e protect) u v := by
  constructor
  · intro path
    rcases compression_contracts e protect path with f | p
    · exact (noFree f).elim
    · exact p
  · exact compression_expands e protect
end Compression

/-- The unprotected strict component cannot reject its own traces:
    a free step from the diagonal stays on the diagonal. -/
theorem no_free_failure {strict : State → Label → State → Prop}
    {extra : Entry → State → Label → State → Prop} (funct : Functional strict)
    (s : State) : ¬ free (edge strict extra) (start s) none := by
  intro h
  have eq : ∀ h, Legal (WithExtra strict extra (fun _ => true)) s h ↔ Legal strict s h := by
    intro h
    have he : WithExtra strict extra (fun _ => true) = strict := by
      funext x a y
      apply propext
      simp [WithExtra]
    rw [he]
  exact (safe_iff_disconnect funct (fun _ => true) s).mp eq
    (reach_mono (fun _ _ st => ⟨none,st,trivial⟩) h)

/-- Exact reduction, for all masks simultaneously, to a graph without
    undeletable edges. The edge relation is a mathematical closure;
    this theorem does not by itself implement finite graph enumeration. -/
theorem safe_iff_label_cut {strict : State → Label → State → Prop}
    {extra : Entry → State → Label → State → Prop} (funct : Functional strict)
    (protect : Entry → Bool) (s : State) :
    (∀ h, Legal (WithExtra strict extra protect) s h ↔ Legal strict s h) ↔
      ¬ Reach (cutEdge (edge strict extra) protect) (start s) none :=
  (safe_iff_disconnect funct protect s).trans
    (not_congr (compression_iff _ protect (no_free_failure funct s)))

#print axioms safe_iff_label_cut
#print axioms compression_iff

section Bound
variable [DecidableEq Vertex]

/-- Delete all source-occurrences of one vertex by choosing the tail
    following its final occurrence, if it occurs at all. -/
theorem prune_walk {e : Vertex → Vertex → Prop} (cut : Vertex) {u v : Vertex}
    {n : Nat} (p : Walk e u n v) :
    Reach (fun x y => e x y ∧ x ≠ cut) u v ∨
      ∃ w, e cut w ∧ Reach (fun x y => e x y ∧ x ≠ cut) w v := by
  induction p with
  | nil => exact Or.inl ⟨0,.nil _⟩
  | @cons u x n v first tail ih =>
    rcases ih with ⟨k,t⟩ | last
    · by_cases hu : u = cut
      · subst u
        exact Or.inr ⟨x,first,k,t⟩
      · exact Or.inl ⟨k+1,.cons ⟨first,hu⟩ t⟩
    · exact Or.inr last

/-- Every reachable target has a path of length at most the number of
    possible sources listed. No assumption of an acyclic graph is needed.
    The target (here, a terminal sink) need not be counted. -/
theorem bounded_reach (e : Vertex → Vertex → Prop) (available : List Vertex)
    (cover : ∀ u v, e u v → u ∈ available) {u v : Vertex}
    (h : Reach e u v) : ∃ k, k ≤ available.length ∧ Walk e u k v := by
  generalize hN : available.length = N
  induction N using Nat.strongRecOn generalizing e available u v with
  | ind N ih =>
    by_cases eq : u = v
    · subst v
      exact ⟨0,by omega,.nil _⟩
    · obtain ⟨n,p⟩ := h
      obtain hp | ⟨x,head,tail⟩ := prune_walk u p
      · obtain ⟨k,p'⟩ := hp
        cases p' with
        | nil => exact (eq rfl).elim
        | cons first rest => exact (first.2 rfl).elim
      · have mem := cover u x head
        have smaller : (available.erase u).length < N := by
          rw [List.length_erase_of_mem mem]; have pos := List.length_pos_of_mem mem; omega
        have cov : ∀ a b, e a b ∧ a ≠ u → a ∈ available.erase u :=
          fun a b h => (List.mem_erase_of_ne h.2).mpr (cover a b h.1)
        obtain ⟨k,bound,short⟩ := ih _ smaller (fun a b => e a b ∧ a ≠ u) (available.erase u)
          cov tail rfl
        have walk : Walk e x k v := walk_mono (fun _ _ st => st.1) short
        exact ⟨k+1,by rw [List.length_erase_of_mem mem] at bound;
                           have pos := List.length_pos_of_mem mem; omega,.cons head walk⟩
end Bound

section Finite
variable [DecidableEq State]

def pairList (states : List State) : List (Node State) :=
  states.flatMap (fun s => states.map (fun r => some (s,r)))

omit [DecidableEq State] in
theorem pairList_length (states : List State) :
    (pairList states).length = states.length * states.length := by
  unfold pairList
  have helper (xs ys : List State) :
      (xs.flatMap (fun s => ys.map (fun r => some (s,r)))).length = xs.length * ys.length := by
    induction xs with
    | nil => simp
    | cons s rest ih => simp [ih,Nat.add_mul,Nat.add_comm]
  exact helper states states

theorem bounded_bad_witness {strict : State → Label → State → Prop}
    {extra : Entry → State → Label → State → Prop} (funct : Functional strict)
    (states : List State) (all : ∀ s, s ∈ states) (protect : Entry → Bool)
    (s : State) (fail : Reach (permitted (edge strict extra) protect) (start s) none) :
    ∃ h, h.length ≤ states.length * states.length ∧
      Legal (WithExtra strict extra protect) s h ∧ ¬ Legal strict s h := by
  have cov : ∀ u v, permitted (edge strict extra) protect u v → u ∈ pairList states := by
    intro u v st
    obtain ⟨tag,st,_⟩ := st
    cases u with
    | none => exact False.elim st
    | some p =>
      obtain ⟨a,b⟩ := p
      apply List.mem_flatMap.mpr
      exact ⟨a,all a,List.mem_map.mpr ⟨b,all b,rfl⟩⟩
  obtain ⟨n,bound,path⟩ := bounded_reach _ (pairList states) cov fail
  obtain ⟨h,len,ho,hb⟩ := walk_bad funct protect path rfl s s rfl
  exact ⟨h,by rw [len,← pairList_length states]; exact bound,ho,hb⟩
end Finite

#print axioms bounded_bad_witness
end PriorArt.LabelCutForward
