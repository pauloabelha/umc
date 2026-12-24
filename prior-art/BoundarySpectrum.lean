import ResetTable

/-!
No extra control entrances. A true exposure bit permits stops, including
returns from protected launch inlets. The guard records the last return
inlet and makes its next uninterrupted visit reset.
-/
namespace PriorArt.BoundarySpectrum
open ResetTable OperationalQuotient IOLanguage BoundaryInsulation
variable {P : Type}

inductive Phase (P : Type) where
  | root
  | chosen (p : P)
  | scan (p q : P) (n : Nat)
  | tick (p q : P) (n : Nat)
  | test (p q : P) (xs : List P)
  | gap (p q : P) (xs : List P)
  | dead

abbrev Store (P : Type) := Option P × Phase P
def seed : Store P := (none,.root)
def mask (U : P → Bool) (p : P) := !(U p)
def allOpen (U : P → Bool) (xs : List P) : Prop := ∀ p ∈ xs, U p = true
def PairOpen (U : P → Bool) (p q : P) : Prop :=
  p ≠ q ∧ U p = true ∧ U q = true

variable [DecidableEq P]
variable (D : P → Bool) (E : P → P → Nat → Option (List P))

def action (i : P) : Phase P → Option (P × Phase P)
  | .root => some (i,.chosen i)
  | .chosen p =>
    if i = p then none else if D p then some (p,.dead) else some (i,.scan p i 0)
  | .scan p q n =>
    match E p q n with
    | some [] => if i = p then some (q,.dead) else none
    | some (r::rs) =>
      if i = p then some (p,.tick p q (n+1))
      else if i = r then some (r,.gap p q rs) else none
    | none => if i = p then some (p,.tick p q (n+1)) else none
  | .tick p q n => if i = q then some (q,.scan p q n) else none
  | .test p q [] => if i = q then some (p,.dead) else none
  | .test p q (r::rs) => if i = r then some (r,.gap p q rs) else none
  | .gap p q rs => if i = p then some (p,.test p q rs) else none
  | .dead => none

def row (i : P) (s : Store P) : Loc P × Store P :=
  if s.1 = some i then (.inr (),seed)
  else match action D E i s.2 with
  | none => (.inr (),seed)
  | some (j,t) => (.inl j,(some j,t))

theorem returns_reset {i j : P} {s t : Store P}
    (h : row D E i s = (.inl j,t)) :
    row D E j t = (.inr (),seed) := by
  unfold row at h
  split at h
  · cases h
  · split at h
    · cases h
    · cases h
      simp [row]

theorem complete_reset (i : P) (s : Store P) :
    complete (row D E) i s = (.inr (),seed) := by
  unfold complete
  split
  · rename_i j t h
    exact returns_reset D E h
  · rename_i o t h
    unfold row at h
    split at h
    · exact h.symm
    · split at h
      · exact h.symm
      · cases h

def table : Table P := ⟨Store P,seed,row D E,complete_reset D E⟩

theorem bounded_visits (i : P) (s : Unit → Store P) :
    ∃ k, 0 < k ∧ k ≤ 2 ∧
      Common.run (Network.advance (circuit (table D E))) k (DirectedWiring.entryState entry i s) =
        some ⟨.exit (),fun _ => seed⟩ :=
  network_reset_in_two (table D E) i s

variable (U : P → Bool)

def Obstruction : Prop :=
  (∃ p, U p = true ∧ D p = true) ∨
  (∃ p q n xs, PairOpen U p q ∧ E p q n = some xs ∧ allOpen U xs)

private theorem step_safe {i j : P} {s : Store P} {t : Phase P}
    (safe : Safe (table D E) (mask U) s)
    (guard : s.1 ≠ some i)
    (h : action D E i s.2 = some (j,t))
    (opened : U j = true) :
    i = j ∧ Safe (table D E) (mask U) (some j,t) :=
  safe_stop (table D E) (mask U) safe (by simp [table,row,guard,h])
    (by simp [mask,opened])

private theorem chosen_safe {p : P} (h : U p = true)
    (ok : Safe (table D E) (mask U) seed) :
    Safe (table D E) (mask U) (some p,.chosen p) :=
  (step_safe D E U ok (by simp [seed]) rfl h).2

private theorem atom_safe (two : ∀ p : P, ∃ q, q ≠ p)
    {p : P} (h : U p = true)
    (ok : Safe (table D E) (mask U) seed) : D p = false := by
  cases d : D p with
  | false => rfl
  | true =>
    obtain ⟨q,neq⟩ := two p
    have hit := step_safe D E U (i := q) (t := .dead) (chosen_safe D E U h ok)
      (by simpa using Ne.symm neq) (by simp [action,neq,d]) h
    exact False.elim (neq hit.1)

private theorem initial_scan (two : ∀ p : P, ∃ q, q ≠ p)
    {p q : P} (pq : PairOpen U p q)
    (ok : Safe (table D E) (mask U) seed) :
    Safe (table D E) (mask U) (some q,.scan p q 0) := by
  obtain ⟨ne,hp,hq⟩ := pq
  have d := atom_safe D E U two hp ok
  exact (step_safe D E U (chosen_safe D E U hp ok)
    (by simpa using ne) (by simp [action,Ne.symm ne,d]) hq).2

private theorem advance_scan {p q : P} (pq : PairOpen U p q) (n : Nat)
    (safe : Safe (table D E) (mask U) (some q,.scan p q n)) :
    Safe (table D E) (mask U) (some q,.scan p q (n+1)) := by
  obtain ⟨ne,hp,hq⟩ := pq
  have tick : Safe (table D E) (mask U) (some p,.tick p q (n+1)) := by
    cases e : E p q n with
    | none =>
      exact (step_safe D E U safe (by simpa using Ne.symm ne)
        (by simp [action,e]) hp).2
    | some xs =>
      cases xs with
      | nil =>
        have hit := step_safe D E U (i := p) (t := .dead) safe (by simpa using Ne.symm ne)
          (by simp [action,e]) hq
        exact False.elim (ne hit.1)
      | cons r rs =>
        exact (step_safe D E U safe (by simpa using Ne.symm ne)
          (by simp [action,e]) hp).2
  exact (step_safe D E U tick (by simpa using ne) (by simp [action]) hq).2

private theorem scan_safe (two : ∀ p : P, ∃ q, q ≠ p)
    {p q : P} (pq : PairOpen U p q)
    (ok : Safe (table D E) (mask U) seed) (n : Nat) :
    Safe (table D E) (mask U) (some q,.scan p q n) := by
  induction n with
  | zero => exact initial_scan D E U two pq ok
  | succ n ih => exact advance_scan D E U pq n ih

private theorem test_safe {p q : P} (pq : PairOpen U p q)
    (xs : List P) (outside : ∀ r ∈ xs, r ≠ p ∧ r ≠ q)
    (safe : Safe (table D E) (mask U) (some p,.test p q xs)) :
    ¬ allOpen U xs := by
  intro all
  induction xs with
  | nil =>
    have hit := step_safe D E U (i := q) (t := .dead) safe (by simpa using pq.1)
      (by simp [action]) pq.2.1
    exact pq.1 hit.1.symm
  | cons r rs ih =>
    have ne := outside r (by simp)
    have openR := all r (by simp)
    have gap := (step_safe D E U (i := r) (t := .gap p q rs) safe (by simpa using Ne.symm ne.1)
      (by simp [action]) openR).2
    have next := (step_safe D E U (i := p) (t := .test p q rs) gap (by simpa using ne.1)
      (by simp [action]) pq.2.1).2
    exact ih (fun z hz => outside z (by simp [hz])) next
      (fun z hz => all z (by simp [hz]))

theorem safety_implies (two : ∀ p : P, ∃ q, q ≠ p)
    (outside : ∀ p q n xs, E p q n = some xs → ∀ r ∈ xs, r ≠ p ∧ r ≠ q)
    (ok : Safe (table D E) (mask U) seed) : ¬ Obstruction D E U := by
  rintro (⟨p,hp,d⟩|⟨p,q,n,xs,pq,e,all⟩)
  · rw [atom_safe D E U two hp ok] at d
    cases d
  · have safe := scan_safe D E U two pq ok n
    cases xs with
    | nil =>
      have hit := step_safe D E U (i := p) (t := .dead) safe (by simpa using Ne.symm pq.1)
        (by simp [action,e]) pq.2.2
      exact pq.1 hit.1
    | cons r rs =>
      have ne := outside p q n (r::rs) e r (by simp)
      have gap := (step_safe D E U (i := r) (t := .gap p q rs) safe (by simpa using Ne.symm ne.2)
        (by simp [action,e,ne.1]) (all r (by simp))).2
      have next := (step_safe D E U (i := p) (t := .test p q rs) gap (by simpa using ne.1)
        (by simp [action]) pq.2.1).2
      exact test_safe D E U pq rs
        (fun z hz => outside p q n (r::rs) e z (by simp [hz])) next
        (fun z hz => all z (by simp [hz]))

private def Inv : Phase P → Prop
  | .root => True
  | .chosen p => U p = true
  | .scan p q _ | .tick p q _ => PairOpen U p q
  | .test p q xs | .gap p q xs => PairOpen U p q ∧ ¬ allOpen U xs
  | .dead => False

private theorem action_sound (no : ¬ Obstruction D E U)
    {i j : P} {s t : Phase P} (inv : Inv U s)
    (h : action D E i s = some (j,t)) (op : U j = true) :
    i = j ∧ Inv U t := by
  cases s with
  | root => cases h; exact ⟨rfl,op⟩
  | chosen p =>
    by_cases eq : i = p
    · simp [action,eq] at h
    · cases d : D p with
      | true => exact False.elim (no (.inl ⟨p,inv,d⟩))
      | false =>
        simp [action,eq,d] at h
        rcases h with ⟨rfl,rfl⟩
        exact ⟨rfl,Ne.symm eq,inv,op⟩
  | scan p q n =>
    have pq : PairOpen U p q := inv
    cases e : E p q n with
    | none =>
      by_cases eq : i=p <;> simp [action,e,eq] at h
      rcases h with ⟨rfl,rfl⟩
      exact ⟨eq,pq⟩
    | some xs =>
      cases xs with
      | nil => exact False.elim (no (.inr ⟨p,q,n,[],pq,e,by simp [allOpen]⟩))
      | cons r rs =>
        by_cases eq : i=p
        · simp [action,e,eq] at h
          rcases h with ⟨rfl,rfl⟩
          exact ⟨eq,pq⟩
        · by_cases er : i=r
          · subst i
            simp [action,e,eq] at h
            rcases h with ⟨rfl,rfl⟩
            refine ⟨rfl,pq,?_⟩
            intro all
            apply no (.inr ⟨p,q,n,r::rs,pq,e,?_⟩)
            intro z hz
            rcases List.mem_cons.mp hz with rfl|hz
            · exact op
            · exact all z hz
          · simp [action,e,eq,er] at h
  | tick p q n =>
    by_cases eq : i=q <;> simp [action,eq] at h
    rcases h with ⟨rfl,rfl⟩
    exact ⟨eq,inv⟩
  | test p q xs =>
    cases xs with
    | nil => exact False.elim (inv.2 (by simp [allOpen]))
    | cons r rs =>
      by_cases eq : i=r <;> simp [action,eq] at h
      rcases h with ⟨rfl,rfl⟩
      refine ⟨eq,inv.1,?_⟩
      intro all
      apply inv.2
      intro z hz
      rcases List.mem_cons.mp hz with rfl|hz
      · exact op
      · exact all z hz
  | gap p q xs =>
    by_cases eq : i=p <;> simp [action,eq] at h
    rcases h with ⟨rfl,rfl⟩
    exact ⟨eq,inv⟩
  | dead => exact False.elim inv

theorem safety_of_no (no : ¬ Obstruction D E U) :
    Safe (table D E) (mask U) seed := by
  refine safe_of_invariant (table D E) (mask U) (fun s => Inv U s.2) trivial ?_ seed trivial
  intro s i j t inv h op
  change row D E i s = (.inl j,t) at h
  unfold row at h
  split at h
  · cases h
  · split at h
    · cases h
    · rename_i a b e
      cases h
      exact action_sound D E U no inv e (by simpa [mask] using op)

theorem safety_iff (two : ∀ p : P, ∃ q, q ≠ p)
    (outside : ∀ p q n xs, E p q n = some xs → ∀ r ∈ xs, r ≠ p ∧ r ≠ q) :
    Safe (table D E) (mask U) seed ↔ ¬ Obstruction D E U :=
  ⟨safety_implies D E U two outside,safety_of_no D E U⟩

theorem quotient_iff (two : ∀ p : P, ∃ q, q ≠ p)
    (outside : ∀ p q n xs, E p q n = some xs → ∀ r ∈ xs, r ≠ p ∧ r ≠ q)
    (aux : P → Store P) :
    (∀ w, wrappedQuotient (circuit (table D E)) entry (mask U) aux
      (constStore (table D E) seed) w ↔
      ∃ calls, Decorated w calls ∧
        accepts (DirectedWiring.hidden (circuit (table D E)) entry)
          (constStore (table D E) seed) calls) ↔ ¬ Obstruction D E U :=
  (safe_quotient_iff (table D E) (mask U) aux seed).trans
    (safety_iff D E U two outside)



/-! A single effective enumeration of finite supports suffices. -/

def only (p : P) (q : P) : Bool := decide (q = p)
def Listed (L : Nat → Option (List P)) (U : P → Bool) : Prop :=
  ∃ n xs, L n = some xs ∧ allOpen U xs

def extra (p q : P) (xs : List P) :=
  xs.filter (fun r => decide (r ≠ p ∧ r ≠ q))

def pairEnum (L : Nat → Option (List P)) (p q : P) (n : Nat) : Option (List P) :=
  match L n with
  | none => none
  | some xs => if p ∈ xs ∧ q ∈ xs then some (extra p q xs) else none

theorem pairEnum_spec {L : Nat → Option (List P)} {p q : P} {n : Nat} {ys : List P} :
    pairEnum L p q n = some ys ↔
      ∃ xs, L n = some xs ∧ p ∈ xs ∧ q ∈ xs ∧ ys = extra p q xs := by
  cases e : L n with
  | none => simp [pairEnum,e]
  | some xs =>
    by_cases h : p ∈ xs ∧ q ∈ xs
    · simp [pairEnum,e,h,eq_comm]
    · simp [pairEnum,e,h]
      exact fun hp hq _ => h ⟨hp,hq⟩

theorem pairEnum_outside (L : Nat → Option (List P)) :
    ∀ p q n ys, pairEnum L p q n = some ys → ∀ r ∈ ys, r ≠ p ∧ r ≠ q := by
  intro p q n ys h r hr
  obtain ⟨xs,_,_,_,rfl⟩ := pairEnum_spec.mp h
  simpa [extra] using (List.mem_filter.mp hr).2

theorem extra_open {p q : P} {xs : List P}
    (hp : U p = true) (hq : U q = true) :
    allOpen U (extra p q xs) ↔ allOpen U xs := by
  constructor
  · intro h r hr
    by_cases rp : r = p
    · simpa [rp] using hp
    by_cases rq : r = q
    · simpa [rq] using hq
    exact h r (by simp [extra,hr,rp,rq])
  · intro h r hr
    exact h r (List.mem_filter.mp hr).1

theorem obstruction_iff_target (R : (P → Bool) → Prop)
    (mono : ∀ V W, (∀ p, V p = true → W p = true) → R V → R W)
    (base : ¬ R (fun _ => false))
    (atoms : ∀ p, D p = true ↔ R (only p))
    (L : Nat → Option (List P))
    (listing : ∀ V, R V ↔ Listed L V) :
    Obstruction D (pairEnum L) U ↔ R U := by
  constructor
  · rintro (⟨p,hp,d⟩|⟨p,q,n,ys,pq,e,all⟩)
    · apply mono (only p) U ?_ ((atoms p).mp d)
      intro r hr
      have rp : r = p := by simpa [only] using hr
      simpa [rp] using hp
    · obtain ⟨xs,ex,_,_,rfl⟩ := pairEnum_spec.mp e
      exact (listing U).mpr ⟨n,xs,ex,(extra_open U pq.2.1 pq.2.2).mp all⟩
  · intro fail
    obtain ⟨n,xs,e,all⟩ := (listing U).mp fail
    cases xs with
    | nil =>
      exact False.elim (base ((listing _).mpr ⟨n,[],e,by simp [allOpen]⟩))
    | cons p xs =>
      have hp := all p (by simp)
      by_cases h : ∃ q ∈ xs, q ≠ p
      · obtain ⟨q,hq,ne⟩ := h
        have opq := all q (by simp [hq])
        exact .inr ⟨p,q,n,extra p q (p::xs),⟨Ne.symm ne,hp,opq⟩,
          pairEnum_spec.mpr ⟨p::xs,e,by simp,by simp [hq],rfl⟩,
          (extra_open U hp opq).mpr all⟩
      · refine .inl ⟨p,hp,(atoms p).mpr ((listing _).mpr ⟨n,p::xs,e,?_⟩)⟩
        intro r hr
        simp only [only,decide_eq_true_eq]
        rcases List.mem_cons.mp hr with rfl|hr
        · rfl
        · exact Classical.byContradiction (fun ne => h ⟨r,hr,ne⟩)

/-- Exact realization using the original type P as the public interface.
    The listing supplies effective positive evidence and atoms supply
    decidable tests. R means unsafety. -/
theorem representation (R : (P → Bool) → Prop)
    (two : ∀ p : P, ∃ q, q ≠ p)
    (mono : ∀ V W, (∀ p, V p = true → W p = true) → R V → R W)
    (base : ¬ R (fun _ => false))
    (atoms : ∀ p, D p = true ↔ R (only p))
    (L : Nat → Option (List P))
    (listing : ∀ V, R V ↔ Listed L V)
    (aux : P → Store P) :
    (∀ w, wrappedQuotient (circuit (table D (pairEnum L))) entry (mask U) aux
      (constStore (table D (pairEnum L)) seed) w ↔
      ∃ calls, Decorated w calls ∧
        accepts (DirectedWiring.hidden (circuit (table D (pairEnum L))) entry)
          (constStore (table D (pairEnum L)) seed) calls) ↔ ¬ R U := by
  rw [quotient_iff D (pairEnum L) U two (pairEnum_outside L) aux,
    obstruction_iff_target D U R mono base atoms L listing]

#print axioms bounded_visits
#print axioms representation

/-! Necessity for arbitrary two-visit full-reset tables. -/
section Necessity
variable (g : Table P)

omit [DecidableEq P] in
theorem empty_safe : Safe g (mask (fun _ => false)) g.root :=
  safe_of_invariant g (mask (fun _ => false)) (fun _ => True) trivial
    (fun _ _ _ _ _ _ h => by simp [mask] at h) g.root trivial

omit [DecidableEq P] in
theorem safe_antitone {V W : P → Bool}
    (sub : ∀ p, V p = true → W p = true)
    (safe : Safe g (mask W) g.root) : Safe g (mask V) g.root := by
  intro w
  constructor
  · intro hw
    apply (safe w).mp
    apply SelectiveResidual.legal_mono _ _ _ hw
    intro s a t h
    cases h with
    | strict h => exact .strict h
    | stop i j s t r op =>
      exact .stop _ _ _ _ r (by simpa [mask] using sub j (by simpa [mask] using op))
  · exact SelectiveResidual.legal_mono (fun _ _ _ h => .strict h) _ _

def trial : g.State → List P → Option (List P)
  | _, [] => none
  | s, i::is =>
    match g.row i s with
    | (.inr _,_) => none
    | (.inl j,t) =>
      if i=j then (trial t is).map (j::·) else some [j]

def Clear (s : g.State) : Prop :=
  ∀ is xs, trial g s is = some xs → ¬ allOpen U xs

theorem clear_iff : Safe g (mask U) g.root ↔ Clear U g g.root := by
  constructor
  · have sound (s : g.State) (safe : Safe g (mask U) s) : Clear U g s := by
      intro is
      induction is generalizing s with
      | nil => simp [trial]
      | cons i is ih =>
        intro xs emitted all
        obtain ⟨j,t,h⟩ : ∃ j t, g.row i s = (j,t) := ⟨_,_,rfl⟩
        cases j with
        | inr => simp [trial,h] at emitted
        | inl j =>
          by_cases eq : i=j
          · subst j
            cases e : trial g t is with
            | none => simp [trial,h,e] at emitted
            | some ys =>
              simp [trial,h,e] at emitted
              subst xs
              have op : mask U i = false := by simpa [mask] using all i (by simp)
              exact ih t (safe_stop g _ safe h op).2 ys e (fun p hp => all p (by simp [hp]))
          · simp [trial,h,eq] at emitted
            subst xs
            have op : mask U j = false := by simpa [mask] using all j (by simp)
            exact eq (safe_stop g _ safe h op).1
    exact sound g.root
  · intro hr
    refine safe_of_invariant g (mask U) (Clear U g) hr ?_ g.root hr
    intro s i j t inv h op
    have hp : U j = true := by simpa [mask] using op
    by_cases eq : i=j
    · subst j
      refine ⟨rfl,?_⟩
      intro is xs emitted all
      apply inv (i::is) (i::xs) (by simp [trial,h,emitted])
      intro p hp'
      rcases List.mem_cons.mp hp' with rfl|hh
      · exact hp
      · exact all p hh
    · exact False.elim (inv [i] [j] (by simp [trial,h,eq])
        (fun p mem => by simpa [List.mem_singleton.mp mem] using hp))

theorem enumerated_basis (code : Nat → List P) (onto : Function.Surjective code) :
    Safe g (mask U) g.root ↔ ¬ Listed (fun n => trial g g.root (code n)) U := by
  rw [clear_iff]
  constructor
  · rintro h ⟨n,xs,e,all⟩
    exact h (code n) xs e all
  · intro h is xs e all
    obtain ⟨n,rfl⟩ := onto is
    exact h ⟨n,xs,e,all⟩

def hasCross (ports : List P) (s : g.State) (p : P) : Bool :=
  ports.any (fun q => q != p && match g.row q s with
    | (.inl j,_) => j == p
    | _ => false)

theorem hasCross_iff (ports : List P) (s : g.State) (p : P) :
    hasCross g ports s p = true ↔ ∃ q ∈ ports, q ≠ p ∧ ∃ t, g.row q s = (.inl p,t) := by
  simp only [hasCross,List.any_eq_true,Bool.and_eq_true,bne_iff_ne]
  apply exists_congr
  intro q
  apply and_congr_right
  intro _
  apply and_congr_right
  intro _
  obtain ⟨j,t,e⟩ : ∃ j t, g.row q s = (j,t) := ⟨_,_,rfl⟩
  cases j with
  | inr => simp [e]
  | inl j => simp [e]

def singletonFailure (ports : List P) (p : P) : Bool :=
  hasCross g ports g.root p ||
    match g.row p g.root with
    | (.inl j,t) => j == p && hasCross g ports t p
    | _ => false

theorem singleton_test (ports : List P) (covers : ∀ p, p ∈ ports) (p : P) :
    Safe g (mask (only p)) g.root ↔ singletonFailure g ports p = false := by
  have opened : mask (only p) p = false := by simp [mask,only]
  constructor
  · intro safe
    have clear (s : g.State) (hs : Safe g (mask (only p)) s) :
        hasCross g ports s p = false := by
      cases e : hasCross g ports s p with
      | false => rfl
      | true =>
        obtain ⟨q,_,ne,t,h⟩ := (hasCross_iff g ports s p).mp e
        exact False.elim (ne (safe_stop g _ hs h opened).1)
    simp only [singletonFailure,clear g.root safe,Bool.false_or]
    obtain ⟨j,t,e⟩ : ∃ j t, g.row p g.root = (j,t) := ⟨_,_,rfl⟩
    cases j with
    | inr => simp [e]
    | inl j =>
      by_cases eq : j=p
      · subst j
        simp [e,clear t (safe_stop g _ safe e opened).2]
      · simp [e,eq]
  · intro test
    have first : hasCross g ports g.root p = false := by
      cases e : hasCross g ports g.root p <;> simp_all [singletonFailure]
    have second (s : g.State) (h : g.row p g.root = (.inl p,s)) :
        hasCross g ports s p = false := by
      simpa [singletonFailure,first,h] using test
    refine safe_of_invariant g (mask (only p))
      (fun s => s = g.root ∨ g.row p g.root = (.inl p,s)) (Or.inl rfl) ?_ g.root (Or.inl rfl)
    intro s i j t inv h op
    have eq : j=p := by simpa [mask,only] using op
    subst j
    have clear : hasCross g ports s p = false := by
      rcases inv with rfl|hs
      · exact first
      · exact second s hs
    have ip : i=p := by
      by_cases ne : i=p
      · exact ne
      · have bad := (hasCross_iff g ports s p).mpr ⟨i,covers i,ne,t,h⟩
        simp [clear] at bad
    subst i
    refine ⟨rfl,?_⟩
    rcases inv with rfl|hs
    · exact Or.inr h
    · have reset := g.resets p g.root
      simp [complete,hs,h] at reset

end Necessity

/-! Square-zero factorization for arbitrary partial functions. -/
section Algebra
variable {X : Type} (F : X → Option X)
def a : X × Bool → Option (X × Bool)
  | (x,false) => some (x,true)
  | (_,true) => none
def b : X × Bool → Option (X × Bool)
  | (x,true) => (F x).map (fun y => (y,false))
  | (_,false) => none
def ab (s : X × Bool) : Option (X × Bool) := (a s).bind (b F)

theorem a_square (s : X × Bool) : (a s).bind a = none := by
  rcases s with ⟨x,i⟩
  cases i <;> rfl

theorem b_square (s : X × Bool) : (b F s).bind (b F) = none := by
  rcases s with ⟨x,i⟩
  cases i
  · rfl
  · cases hx : F x <;> simp [b,hx]

theorem ab_iterate (n : Nat) (x : X) :
    Common.run (ab F) n (x,false) = (Common.run F n x).map (fun y => (y,false)) := by
  induction n generalizing x with
  | zero => rfl
  | succ n ih =>
    cases e : F x with
    | none => simp [Common.run,ab,a,b,e]
    | some y => simpa [Common.run,ab,a,b,e] using ih y

end Algebra

#print axioms empty_safe
#print axioms safe_antitone
#print axioms enumerated_basis
#print axioms singleton_test
#print axioms a_square
#print axioms b_square
#print axioms ab_iterate

/-- The semantic data for the four conditions, using total enumerators
    of positive finite evidence as the effective presentation. The
    Boolean tests and enumerators must be computable for the classical
    arithmetical-hierarchy corollary; Lean's Type alone asserts no such
    computability. -/
structure SpectrumData (R : (P → Bool) → Prop) where
  empty : ¬ R (fun _ => false)
  mono : ∀ V W, (∀ p, V p = true → W p = true) → R V → R W
  atom : P → Bool
  atom_iff : ∀ p, atom p = true ↔ R (only p)
  enumeration : Nat → Option (List P)
  listing : ∀ U, R U ↔ Listed enumeration U

def Realizes (g : Table P) (R : (P → Bool) → Prop) :=
  ∀ U, Safe g (mask U) g.root ↔ ¬ R U

def extract (g : Table P) (R : (P → Bool) → Prop)
    (real : Realizes g R)
    (ports : List P) (covers : ∀ p, p ∈ ports)
    (code : Nat → List P) (onto : Function.Surjective code) :
    SpectrumData R where
  empty := (real _).mp (empty_safe g)
  mono := by
    intro V W sub fail
    apply Classical.byContradiction
    intro safe
    exact ((real V).mp (safe_antitone g sub ((real W).mpr safe))) fail
  atom := singletonFailure g ports
  atom_iff := by
    intro p
    have h := (real (only p)).symm.trans (singleton_test g ports covers p)
    cases e : singletonFailure g ports p <;> simp [e] at h ⊢
    · exact h
    · exact h
  enumeration := fun n => trial g g.root (code n)
  listing := by
    intro U
    have h := (real U).symm.trans (enumerated_basis U g code onto)
    constructor
    · intro r
      exact Classical.byContradiction (fun e => (h.mpr e) r)
    · intro r
      exact Classical.byContradiction (fun n => (h.mp n) r)

def construct {R : (P → Bool) → Prop} (s : SpectrumData R) : Table P :=
  table s.atom (pairEnum s.enumeration)

theorem construct_correct {R : (P → Bool) → Prop} (s : SpectrumData R)
    (two : ∀ p : P, ∃ q, q ≠ p) :
    Realizes (construct s) R := by
  intro U
  change Safe (table s.atom (pairEnum s.enumeration)) (mask U) seed ↔ ¬ R U
  rw [safety_iff s.atom (pairEnum s.enumeration) U two (pairEnum_outside s.enumeration),
    obstruction_iff_target s.atom U R s.mono s.empty s.atom_iff s.enumeration s.listing]

theorem exact_representation (R : (P → Bool) → Prop)
    (two : ∀ p : P, ∃ q, q ≠ p)
    (ports : List P) (covers : ∀ p, p ∈ ports)
    (code : Nat → List P) (onto : Function.Surjective code) :
    (∃ g : Table P, Realizes g R) ↔ Nonempty (SpectrumData R) := by
  constructor
  · rintro ⟨g,real⟩
    exact ⟨extract g R real ports covers code onto⟩
  · rintro ⟨s⟩
    exact ⟨construct s,construct_correct s two⟩

/-- A parameterized input family uses the same state type and row code
    for every immutable input, with no additional public labels. -/
theorem family {X : Type} (R : X → (P → Bool) → Prop)
    (s : ∀ x, SpectrumData (R x))
    (two : ∀ p : P, ∃ q, q ≠ p) :
    ∀ x, Realizes (construct (s x)) (R x) :=
  fun x => construct_correct (s x) two

#print axioms exact_representation
#print axioms family

def selfReturn (g : Table P) (p : P) (s : g.State) : Option g.State :=
  match g.row p s with
  | (.inl q,t) => if p=q then some t else none
  | _ => none

theorem selfReturn_square (g : Table P) (p : P) (s : g.State) :
    (selfReturn g p s).bind (selfReturn g p) = none := by
  obtain ⟨j,t,e⟩ : ∃ j t, g.row p s = (j,t) := ⟨_,_,rfl⟩
  cases j with
  | inr => simp [selfReturn,e]
  | inl q =>
    by_cases eq : p=q
    · subst q
      have r := g.resets p s
      simp only [complete,e] at r
      simp [selfReturn,e,r]
    · simp [selfReturn,e,eq]

#print axioms selfReturn_square
end PriorArt.BoundarySpectrum
