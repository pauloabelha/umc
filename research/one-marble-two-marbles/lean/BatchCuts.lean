import Std

/-!
Nested entry counts for unary batch processors. The theorem compares
already observed prefixes. No ordering of the scheduling choices is imposed.

All internal inputs to a child are described by its embedded copy of the
parent network. Only external predecessor firings count as child entries.
Projection and global termination are established in the strip modules.
-/
namespace BatchCuts

variable {V : Type} [DecidableEq V]

structure Network (V : Type) where
  load : V → Nat
  pred : V → List V
  /-- Number of tokens sent from u to v by the j-th firing, numbered from zero. -/
  mass : V → V → Nat → Nat

variable {G : Network V}

/-- Conservative routing and periodicity are unnecessary for this lemma. -/
def sent (G : Network V) (u v : V) : Nat → Nat
  | 0 => 0
  | j+1 => sent G u v j + G.mass u v j

omit [DecidableEq V] in
theorem sent_mono (u v : V) {i j : Nat} (h : i ≤ j) :
    sent G u v i ≤ sent G u v j := by
  induction j with
  | zero => simp [Nat.eq_zero_of_le_zero h]
  | succ j ih =>
    by_cases e : i = j+1
    · exact e ▸ Nat.le_refl _
    · rw [sent]
      exact Nat.le_trans (ih (by omega)) (Nat.le_add_right _ _)

def fromSites (G : Network V) (n : V → Nat) (v : V) : List V → Nat
  | [] => 0
  | u::us => sent G u v (n u) + fromSites G n v us

omit [DecidableEq V] in
theorem from_mono {n m : V → Nat} (h : ∀ v, n v ≤ m v) (v : V) (us : List V) :
    fromSites G n v us ≤ fromSites G m v us := by
  induction us with
  | nil => exact Nat.le_refl _
  | cons u us ih => exact Nat.add_le_add (sent_mono u v (h u)) ih

def incoming (G : Network V) (n : V → Nat) (v : V) :=
  fromSites G n v (G.pred v)

def count (w : List V) (v : V) := w.count v

def Enabled (G : Network V) (a n : V → Nat) (v : V) : Prop :=
  (n v+1)*G.load v ≤ a v + incoming G n v

/-- A budget can be a vector of counts, even one obtained by projection. -/
def Quiet (G : Network V) (a n : V → Nat) : Prop :=
  ∀ v, ¬Enabled G a n v

/-- Lists of firings have the newest firing at the front. -/
inductive Legal (G : Network V) (a : V → Nat) : List V → Prop where
  | nil : Legal G a []
  | fire {v w} : Legal G a w → Enabled G a (count w) v → Legal G a (v::w)

theorem least_action {a b n : V → Nat} {w : List V}
    (supply : ∀ v, a v ≤ b v) (run : Legal G a w) (budget : Quiet G b n) :
    ∀ v, count w v ≤ n v := by
  induction run with
  | nil => intro v; simp [count]
  | @fire u w _ move ih =>
    intro v
    by_cases e : u = v
    · subst v
      have bound : a u + incoming G (count w) u ≤ b u + incoming G n u :=
        Nat.add_le_add (supply u) (from_mono ih u (G.pred u))
      have lt : count w u < n u := by
        apply Nat.lt_of_not_ge
        intro h
        exact budget u (Nat.le_trans (Nat.mul_le_mul_right (G.load u) (Nat.succ_le_succ h))
          (Nat.le_trans move bound))
      simpa [count] using Nat.succ_le_of_lt lt
    · simpa [count,e] using ih v

theorem length_mono {w z : List V}
    (h : ∀ v, count w v ≤ count z v) : w.length ≤ z.length := by
  unfold count at h
  induction w generalizing z with
  | nil => simp
  | cons v w ih =>
    have e := h v
    simp only [List.count_cons, BEq.rfl, if_true] at e
    have mem : v ∈ z := List.count_pos_iff.mp (by omega)
    have f : w.length ≤ (z.erase v).length := by
      apply ih
      intro u
      have a := h u
      rw [List.count_cons] at a
      rw [List.count_erase]
      omega
    rw [List.length_erase_of_mem mem] at f
    have := List.length_pos_of_mem mem
    simp only [List.length_cons]
    omega

/-- Supply only the entries to date. Extend that particular prefix until
    no site in the isolated network is eligible to fire. -/
theorem extend_to_quiet {a b : V → Nat} {w z : List V}
    (supply : ∀ v, a v ≤ b v) (run : Legal G a w)
    (budget : Quiet G b (count z)) :
    ∃ e, Legal G a (e++w) ∧ Quiet G a (count (e++w)) := by
  suffices ∀ fuel, z.length ≤ w.length + fuel →
      ∃ e, Legal G a (e++w) ∧ Quiet G a (count (e++w)) from
    this z.length (Nat.le_add_left _ _)
  intro fuel
  induction fuel generalizing w with
  | zero =>
    intro h
    refine ⟨[],run,?_⟩
    intro v enabled
    have more : Legal G a (v::w) := Legal.fire run enabled
    have stuck := length_mono (least_action supply more budget)
    simp only [List.length_cons] at stuck
    omega
  | succ fuel ih =>
    intro h
    by_cases quiet : Quiet G a (count w)
    · exact ⟨[],run,quiet⟩
    · obtain ⟨v,hv⟩ := Classical.not_forall.mp quiet
      have more : Legal G a (v::w) := Legal.fire run (Classical.byContradiction hv)
      obtain ⟨e,r,q⟩ := ih more (by simp only [List.length_cons]; omega)
      exact ⟨e++[v],by simpa using r,by simpa using q⟩

/-- Inside the network is a deeper copy of it. List the predecessors inside
    the copy first and the additional, outside predecessors last. -/
structure Cone (G : Network V) where
  embed : V → V
  depth : V → Nat
  deeper : ∀ v, depth v < depth (embed v)
  outside : V → List V
  same_load : ∀ v, G.load (embed v) = G.load v
  same_output : ∀ u v i, G.mass (embed u) (embed v) i = G.mass u v i
  edges : ∀ v, G.pred (embed v) = (G.pred v).map embed ++ outside v

def entries (C : Cone G) (w : List V) (v : V) :=
  fromSites G (count w) (C.embed v) (C.outside v)

theorem split (C : Cone G) (w : List V) (v : V) :
    incoming G (count w) (C.embed v) =
      incoming G (fun u => count w (C.embed u)) v + entries C w v := by
  have eq (u : V) (k : Nat) :
      sent G (C.embed u) (C.embed v) k = sent G u v k := by
    induction k with
    | zero => rfl
    | succ k ih => simp only [sent,ih,C.same_output]
  unfold incoming entries
  rw [C.edges]
  induction G.pred v with
  | nil => simp [fromSites]
  | cons u us ih => simp only [List.map_cons,List.cons_append,fromSites,eq,ih,Nat.add_assoc]

omit [DecidableEq V] in
private theorem depth_bound (C : Cone G) (l : List V) :
    ∃ m, ∀ v ∈ l, C.depth v ≤ m := by
  induction l with
  | nil => exact ⟨0,by simp⟩
  | cons a l ih =>
    obtain ⟨m,hm⟩ := ih
    refine ⟨max (C.depth a) m, ?_⟩
    intro v hv
    rcases List.mem_cons.mp hv with e|e
    · subst v; omega
    · have := hm v e
      omega

/-- A nested comparison at an arbitrary prefix rules out any finite quiet
    budget for the outer network, even if more outer entries will follow. -/
theorem nested (C : Cone G) {a b : V → Nat} {w : List V}
    (run : Legal G a w) (used : w ≠ [])
    (comparable : ∀ v, a v ≤ entries C w v)
    (later : ∀ v, a v ≤ b v) :
    ¬∃ z : List V, Quiet G b (count z) := by
  rintro ⟨z,cap⟩
  obtain ⟨e,legal,done⟩ := extend_to_quiet later run cap
  let y := e++w
  have upper : Quiet G a (fun u => count y (C.embed u)) := by
    intro v yes
    have h : a v ≤ entries C y v := Nat.le_trans (comparable v) (from_mono
      (fun u => show count w u ≤ count y u by simp [count,y]) _ _)
    apply done (C.embed v)
    change Enabled G a (count y) (C.embed v)
    unfold Enabled at yes ⊢
    rw [C.same_load,split C]
    dsimp only at yes
    omega
  have chain := least_action (fun v => Nat.le_refl (a v)) legal upper
  obtain ⟨m,hm⟩ := depth_bound C y
  have grow (n : Nat) : ∃ v ∈ y, n ≤ C.depth v := by
    induction n with
    | zero =>
      obtain ⟨v,hv⟩ := List.exists_mem_of_ne_nil w used
      exact ⟨v, List.mem_append.mpr (Or.inr hv), Nat.zero_le _⟩
    | succ n ih =>
      obtain ⟨v,hv,ge⟩ := ih
      exact ⟨C.embed v,List.count_pos_iff.mp (Nat.lt_of_lt_of_le (List.count_pos_iff.mpr hv)
        (chain v)),Nat.lt_of_le_of_lt ge (C.deeper v)⟩
  obtain ⟨v,hv,ge⟩ := grow (m+1)
  exact (Nat.not_lt.mpr (hm v hv)) ge

#print axioms least_action
#print axioms extend_to_quiet
#print axioms nested
end BatchCuts
