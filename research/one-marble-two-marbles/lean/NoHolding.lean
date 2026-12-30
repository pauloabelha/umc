import Std

/-!
A promise reduction for a finite stock of travellers without holding.
A move can change only the current vertex's visit count. The route may
depend on the fixed identity of the traveller. Every possible outlet
recurs at arbitrarily high counts. This includes cyclic levers and
constant material sorters. Any list covering the travellers can serve
as the order for a serial decision, without a distinctness assumption.

An infinite fair schedule is presented as a finite prefix followed by
finite rounds each containing every identity at least once. A turn of
a traveller that has already exited is a no-op. Round lengths need not
be bounded. Absorption persists, so it suffices to observe the boundaries.
-/
namespace NoHolding
variable {I V : Type} [DecidableEq I] [DecidableEq V]

structure Graph (I V : Type) where
  route : I → V → Nat → Option V
  repeats : ∀ i v n k, ∃ m, k ≤ m ∧ route i v m = route i v n

structure State (I V : Type) [DecidableEq V] where
  pos : I → Option V
  count : V → Nat
  archive : List V
  agrees : ∀ v, count v = archive.count v

variable (G : Graph I V)

def move (s : State I V) (i : I) : State I V :=
  match s.pos i with
  | none => s
  | some v =>
    ⟨fun j => if i = j then G.route i v (s.count v) else s.pos j,
     (fun u => if v = u then s.count u + 1 else s.count u),v::s.archive,
     by intro u; by_cases e : v=u <;> simp [e,s.agrees]⟩

def run (s : State I V) : List I → State I V
  | [] => s
  | i::xs => run (move G s i) xs

theorem append (s : State I V) (u v : List I) :
    run G s (u++v) = run G (run G s u) v := by
  induction u generalizing s with
  | nil => rfl
  | cons i u ih => exact ih (move G s i)

omit [DecidableEq I] in
theorem rep_add (n k : Nat) (a : I) :
    List.replicate (n+k) a = List.replicate n a ++ List.replicate k a := by
  induction n with
  | zero => simp
  | succ n ih => rw [Nat.succ_add,List.replicate_succ,ih,List.replicate_succ, List.cons_append]

def solo (s : State I V) (i : I) (n : Nat) := run G s (List.replicate n i)

theorem solo_next (s : State I V) (i : I) (n : Nat) :
    solo G s i (n+1) = move G (solo G s i n) i := by
  unfold solo
  rw [rep_add,append]
  rfl

def Exit (i : I) (s : State I V) := s.pos i = none

def All (s : State I V) := ∀ i, Exit i s

theorem stays {s : State I V} {i : I} (h : Exit i s) (u : List I) :
    Exit i (run G s u) := by
  induction u generalizing s with
  | nil => exact h
  | cons j u ih =>
    apply ih
    by_cases e : j = i
    · subst j
      unfold Exit at *
      simp [move,h]
    · unfold Exit at *
      unfold move
      split <;> simp [e,h]

def Covers (u : List I) := ∀ i, i ∈ u

def rounds (s : State I V) (d : Nat → List I) : Nat → State I V
  | 0 => s
  | n+1 => run G (rounds s d n) (d n)

def Must (P : State I V → Prop) (s : State I V) :=
  ∀ (u : List I) (d : Nat → List I), (∀ n, Covers (d n)) →
    ∃ n, P (rounds G (run G s u) d n)

def May (P : State I V → Prop) (s : State I V) :=
  ∃ u : List I, P (run G s u)

def Promise (P : State I V → Prop) (s : State I V) := May G P s → Must G P s

/-- Every state from which finite additional work can cover an entire
    fair round while staying in Safe has a fair non-accepting continuation. -/
theorem avoid {s : State I V} (Safe : State I V → Prop)
    (P : State I V → Prop) (neg : ∀ z, Safe z → ¬ P z)
    (step : ∀ z, Safe z → ∃ u, Covers u ∧ Safe (run G z u))
    (start : ∃ u, Safe (run G s u)) : ¬ Must G P s := by
  obtain ⟨pre,h⟩ := start
  let S := {z // Safe z}
  let choose := fun z : S => Classical.choose (step z.val z.property)
  have spec (z : S) : Covers (choose z) ∧ Safe (run G z.val (choose z)) :=
    Classical.choose_spec (step z.val z.property)
  let seq := Nat.rec (motive := fun _ => S) ⟨run G s pre,h⟩
    (fun _ z => ⟨_,(spec z).2⟩)
  let d := fun n => choose (seq n)
  have eq (n) : rounds G (run G s pre) d n = (seq n).val := by
    induction n with
    | zero => rfl
    | succ n ih => rw [rounds,ih]
  intro must
  obtain ⟨n,done⟩ := must pre d (fun k => (spec _).1)
  rw [eq] at done
  exact neg _ (seq n).property done

variable (s : State I V) (i : I)

def Recurrent (v : V) := ∀ k, ∃ t, k ≤ t ∧ (solo G s i t).pos i = some v

theorem mono (v : V) {r t : Nat} (h : r ≤ t) :
    (solo G s i r).count v ≤ (solo G s i t).count v := by
  induction h with
  | refl => exact Nat.le_refl _
  | @step t _ ih =>
    rw [solo_next]
    unfold move
    split
    · exact ih
    · dsimp; split <;> omega

theorem noise (v : V) (r : Recurrent G s i v) (n : Nat) :
    ∃ t, n ≤ (solo G s i t).count v := by
  induction n with
  | zero => exact ⟨0,Nat.zero_le _⟩
  | succ n ih =>
    obtain ⟨u,hu⟩ := ih
    obtain ⟨t,hut,e⟩ := r u
    have := mono G s i v hut
    refine ⟨t+1,?_⟩
    rw [solo_next]
    simp [move,e]; omega

theorem hit (v : V) (r : Recurrent G s i v) (k m : Nat)
    (lo : (solo G s i k).count v ≤ m) :
    ∃ t, k ≤ t ∧ (solo G s i t).count v = m ∧ (solo G s i t).pos i = some v := by
  obtain ⟨t,high⟩ := noise G s i v r (m+1)
  induction t with
  | zero =>
    have := mono G s i v (Nat.zero_le k)
    omega
  | succ t ih =>
    by_cases more : m+1 ≤ (solo G s i t).count v
    · exact ih more
    have kt : k ≤ t := by
      apply Classical.byContradiction
      intro h
      have := mono G s i v (show t+1 ≤ k from by omega)
      omega
    refine ⟨t,kt,?_⟩
    rw [solo_next] at high
    unfold move at high
    split at high
    · omega
    · rename_i u e
      by_cases uv : u = v
      · subst u
        simp at high
        exact ⟨by omega,e⟩
      · simp [uv] at high
        omega

theorem closed (v : V) (r : Recurrent G s i v) (n : Nat) :
    ∃ u, G.route i v n = some u ∧ Recurrent G s i u := by
  have dest (k : Nat) : ∃ t, k ≤ t ∧ (solo G s i t).pos i = G.route i v n := by
    obtain ⟨m,lo,eq⟩ := G.repeats i v n ((solo G s i k).count v)
    obtain ⟨t,kt,phase,pos⟩ := hit G s i v r k m lo
    refine ⟨t+1,by omega,?_⟩
    rw [solo_next]
    simp [move,pos,phase,eq]
  cases e : G.route i v n with
  | none =>
    obtain ⟨t,_,ht⟩ := dest 0
    obtain ⟨z,tz,hz⟩ := r t
    have ex : Exit i (solo G s i t) := ht.trans e
    have := stays G ex (List.replicate (z-t) i)
    unfold Exit solo at this
    rw [← append,← rep_add,Nat.add_sub_of_le tz] at this
    unfold solo at hz
    rw [this] at hz
    contradiction
  | some u =>
    refine ⟨u,rfl,?_⟩
    intro k
    obtain ⟨t,kt,ht⟩ := dest k
    exact ⟨t,kt,ht.trans e⟩

theorem recurrent_avoids (ids : List I) (all : Covers ids)
    (v : V) (r : Recurrent G s i v) : ¬Must G (Exit i) s := by
  let Safe := fun z : State I V => ∃ v, z.pos i = some v ∧ Recurrent G s i v
  have one (z : State I V) (safe : Safe z) (j : I) : Safe (move G z j) := by
    obtain ⟨u,hu,hr⟩ := safe
    by_cases eq : j = i
    · subst j
      obtain ⟨y,hy,ry⟩ := closed G s i u hr (z.count u)
      exact ⟨y,by simp [move,hu,hy],ry⟩
    · refine ⟨u,?_,hr⟩
      unfold move
      split <;> simp [hu,eq]
  have more (z : State I V) (safe : Safe z) (us : List I) : Safe (run G z us) := by
    induction us generalizing z with
    | nil => exact safe
    | cons j us ih => exact ih _ (one _ safe j)
  apply avoid G Safe (Exit i)
  · rintro z ⟨u,hu,_⟩ h
    unfold Exit at h
    rw [h] at hu
    contradiction
  · exact fun z ok => ⟨ids,all,more z ok ids⟩
  · obtain ⟨t,_,ht⟩ := r 0
    exact ⟨List.replicate t i,v,ht,r⟩

def Match (z : State I V) (k : Nat) :=
  z.pos i = (solo G s i k).pos i ∧
  ∀ t, k ≤ t → ∀ v, (solo G s i t).pos i = some v → z.count v = (solo G s i k).count v

theorem match_next (z : State I V) (k : Nat) (ok : Match G s i z k) :
    Match G s i (move G z i) (k+1) := by
  obtain ⟨pos,counts⟩ := ok
  unfold Match
  rw [solo_next]
  cases e : (solo G s i k).pos i with
  | none =>
    simp only [move,pos,e]
    exact ⟨True.intro,fun t ht v hv => counts t (by omega) v hv⟩
  | some u =>
    have same := counts k (Nat.le_refl _) u e
    constructor
    · simp [move,pos,e,same]
    · intro t ht v hv
      have := counts t (by omega) v hv
      simp [move,pos,e,this]

theorem match_after (z : State I V) (k : Nat) (ok : Match G s i z k) (m : Nat) :
    Match G s i (solo G z i m) (k+m) ∧ ∀ j, j ≠ i → (solo G z i m).pos j = z.pos j := by
  induction m with
  | zero => exact ⟨ok,fun _ _ => rfl⟩
  | succ m ih =>
    rw [solo_next,← Nat.add_assoc]
    refine ⟨match_next G s i _ _ ih.1,?_⟩
    intro j ne
    unfold move
    split <;> simp [ih.2 j ne, Ne.symm ne]

def Aligned (z : State I V) := ∃ k, Match G s i z k

/-- Give j a turn. If j would affect a vertex on the remaining solo
    trajectory, first run i beyond its last solo visit to that vertex. -/
theorem give_turn (last : ∀ v, ∃ m, ∀ t, m ≤ t → (solo G s i t).pos i ≠ some v)
    (z : State I V) (ok : Aligned G s i z) (j : I) :
    ∃ us, j ∈ us ∧ Aligned G s i (run G z us) := by
  obtain ⟨k,m⟩ := ok
  by_cases eq : j = i
  · subst j
    exact ⟨[i],by simp,k+1,match_next G s i z k m⟩
  cases e : z.pos j with
  | none =>
    refine ⟨[j],by simp,k,?_⟩
    simpa [run,move,e]
  | some v =>
    obtain ⟨d,hd⟩ := last v
    obtain ⟨⟨pos,counts⟩,other⟩ := match_after G s i z k m d
    have still := (other j eq).trans e
    refine ⟨List.replicate d i ++ [j],by simp,k+d,?_⟩
    rw [append]
    change Match G s i (move G (solo G z i d) j) (k+d)
    constructor
    · simp [move,still,eq,pos]
    · intro t ht u hu
      have ne : v ≠ u := by
        intro same
        subst u
        exact hd t (by omega) hu
      simp [move,still,ne,counts t ht u hu]

theorem transient_avoids (ids : List I) (all : Covers ids)
    (live : ∀ t, ¬ Exit i (solo G s i t))
    (last : ∀ v, ∃ m, ∀ t, m ≤ t → (solo G s i t).pos i ≠ some v) :
    ¬ Must G (Exit i) s := by
  have many (z : State I V) (ok : Aligned G s i z) (l : List I) :
      ∃ us, (∀ j ∈ l, j ∈ us) ∧ Aligned G s i (run G z us) := by
    induction l generalizing z with
    | nil => exact ⟨[],by simp,ok⟩
    | cons a l ih =>
      obtain ⟨u,mem,again⟩ := give_turn G s i last z ok a
      obtain ⟨v,sub,final⟩ := ih _ again
      refine ⟨u++v,?_,by rw [append]; exact final⟩
      intro j hj
      rcases List.mem_cons.mp hj with rfl|h
      · exact List.mem_append.mpr (Or.inl mem)
      · exact List.mem_append.mpr (Or.inr (sub j h))
  apply avoid G (Aligned G s i) (Exit i)
  · rintro z ⟨t,pos,_⟩ dead
    exact live t (pos.symm.trans dead)
  · intro z ok
    obtain ⟨u,sub,safe⟩ := many z ok ids
    exact ⟨u,fun j => sub j (all j),safe⟩
  · exact ⟨[],0,rfl,fun _ _ _ _ => rfl⟩

theorem solo_necessary (ids : List I) (all : Covers ids) (must : Must G (Exit i) s) :
    ∃ n, Exit i (solo G s i n) := by
  apply Classical.byContradiction
  intro dead
  have last (v : V) : ∃ m, ∀ t, m ≤ t → (solo G s i t).pos i ≠ some v := by
    apply Classical.byContradiction
    intro never
    apply recurrent_avoids G s i ids all v _ must
    intro k
    apply Classical.byContradiction
    intro no
    exact never ⟨k,fun t le e => no ⟨t,le,e⟩⟩
  exact transient_avoids G s i ids all (fun t h => dead ⟨t,h⟩) last must

theorem designated (ids : List I) (all : Covers ids) (p : Promise G (Exit i) s) :
    May G (Exit i) s ↔ ∃ n, Exit i (solo G s i n) :=
  ⟨fun h => solo_necessary G s i ids all (p h),fun ⟨n,h⟩ => ⟨List.replicate n i,h⟩⟩

/-- The solo subroutine returns a number of solo moves producing an exit,
    or none if the solo run never exits. No bound is required. -/
structure Solver where
  answer : State I V → I → Option Nat
  yes : ∀ z j n, answer z j = some n → Exit j (solo G z j n)
  no : ∀ z j, answer z j = none → ∀ n, ¬ Exit j (solo G z j n)

variable (A : Solver G)

def serial (z : State I V) : List I → Bool
  | [] => true
  | j::xs =>
    match A.answer z j with
    | none => false
    | some n => serial (solo G z j n) xs

theorem serial_yes (xs : List I) (yes : serial G A s xs = true) :
    ∃ u, ∀ j ∈ xs, Exit j (run G s u) := by
  induction xs generalizing s with
  | nil => exact ⟨[],by simp⟩
  | cons i xs ih =>
    rw [serial] at yes
    cases eq : A.answer s i with
    | none => simp [eq] at yes
    | some n =>
      rw [eq] at yes
      obtain ⟨u,endpoints⟩ := ih _ yes
      refine ⟨List.replicate n i ++ u,?_⟩
      intro j hj
      rw [append]
      rcases List.mem_cons.mp hj with rfl|mem
      · exact stays G (A.yes _ _ _ eq) u
      · exact endpoints j mem

theorem serial_must (ids : List I) (all : Covers ids)
    (must : Must G All s) (xs : List I) : serial G A s xs = true := by
  induction xs generalizing s with
  | nil => rfl
  | cons j xs ih =>
    rw [serial]
    cases eq : A.answer s j with
    | none =>
      have one : Must G (Exit j) s := by
        intro pre d fair
        obtain ⟨n,h⟩ := must pre d fair
        exact ⟨n,h j⟩
      obtain ⟨n,hit⟩ := solo_necessary G s j ids all one
      exact (A.no s j eq n hit).elim
    | some n =>
      apply ih
      intro pre d fair
      have witness := must (List.replicate n j ++ pre) d fair
      rw [append] at witness
      exact witness

/-- Universal fair absorption, under the schedule-independence promise,
    is decided by serialising the travellers and using only solo queries.
    The promise is needed just once at the original state. -/
theorem serial_iff (ids : List I) (all : Covers ids) (promise : Promise G All s) :
    serial G A s ids = true ↔ Must G All s := by
  constructor
  · intro yes
    obtain ⟨pre,hit⟩ := serial_yes G s A ids yes
    exact promise ⟨pre,fun j => hit j (all j)⟩
  · exact fun must => serial_must G s A ids all must ids

#print axioms closed
#print axioms transient_avoids
#print axioms designated
#print axioms serial_iff
end NoHolding
