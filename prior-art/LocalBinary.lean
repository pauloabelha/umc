import LocalObservation

/-!
Two-state sites, one terminal, two visits. Name each site's initial bit false.
Rows include the destination of their statically wired output tag. A private
inlet need only have a row when it occurs as the second visit of a public call.
The table uses arbitrary default rows elsewhere. No independence assumption is
made about which different bits are simultaneously reachable.
-/

namespace PriorArt.ShortCalls
open Network

structure Binary (J I P : Type) where
  entry : P → J × I
  unique : Function.Injective entry
  write : J × I → Bool → Bool
  wire : J × I → Bool → Option (J × I)
  bound : ∀ p b d, wire (entry p) b = some d →
    ∀ c, (d.1 = (entry p).1 → c = write (entry p) b) → wire d c = none

namespace Binary
variable {J I P : Type} (N : Binary J I P)
abbrev Store (J : Type) := J → Bool
def zero : Store J := fun _ => false
abbrev src (p : P) := (N.entry p).1
def destination (s : Store J) (p : P) := N.wire (N.entry p) (s (N.src p))

variable [DecidableEq J]

def first (s : Store J) (p : P) :=
  update s (N.src p) (N.write (N.entry p) (s (N.src p)))

def finish (s : Store J) (p : P) : Store J :=
  match N.destination s p with
  | none => N.first s p
  | some d => update (N.first s p) d.1 (N.write d (N.first s p d.1))

def calls : Calls (Store J) P :=
  ⟨N.finish, fun s p q t => N.destination s p = some (N.entry q) ∧ t = N.first s p⟩

def Free (j : J) := ∃ p, N.finish zero p j = true
def Seed (p : P) :=
  N.wire (N.entry p) false = some (N.entry p) ∧ N.write (N.entry p) false = true
def Imp (i j : J) :=
  i ≠ j ∧ ∃ p d, N.src p = i ∧ N.wire (N.entry p) true = some d ∧
    d.1 = j ∧ N.write d false = true

inductive Flow (i : J) : J → Prop
  | refl : Flow i i
  | step {k j} : Flow i k → N.Imp k j → Flow i j

def Unconditional (j : J) := ∃ i, N.Free i ∧ N.Flow i j
def Via (a : P) (j : J) := N.Seed a ∧ N.Flow (N.src a) j

variable (W : P → Bool)
def Mark (j : J) := N.Unconditional j ∨ ∃ a, W a = false ∧ N.Via a j
def Attain (j : J) := ∃ s, N.calls.Reach W zero s ∧ s j = true

omit [DecidableEq J] in
theorem remote {p d} (h : N.wire (N.entry p) true = some d)
    (hd : d.1 ≠ N.src p) (c : Bool) : N.wire d c = none :=
  N.bound p true d h c (fun e => (hd e).elim)

theorem first_zero {s : Store J} {p j} (b : s (N.src p) = false) (z : s j = false) :
    N.first s p j = N.first zero p j := by
  simp [first,update,b,z,zero]

theorem finish_zero {s : Store J} {p j} (b : s (N.src p) = false) (z : s j = false) :
    N.finish s p j = N.finish zero p j := by
  have eq : N.destination s p = N.destination zero p := by simp [destination,b,zero]
  unfold finish
  rw [eq]
  cases N.destination zero p with
  | none => exact N.first_zero b z
  | some d =>
    by_cases hj : j = d.1
    · subst j
      simp only [update_at]
      rw [N.first_zero b z]
    · simp only [update_frame _ _ hj]
      exact N.first_zero b z

theorem first_marker {s : Store J} {p j} (h : N.first s p j = true)
    (z : s j = false) : j = N.src p := by
  by_cases eq : j = N.src p
  · exact eq
  · simp [first, update, eq, z] at h

theorem rule {s : Store J} {p j} (h : N.finish s p j = true) (z : s j = false) :
    N.Free j ∨ (s (N.src p) = true ∧ N.Imp (N.src p) j) := by
  cases b : s (N.src p) with
  | false => exact Or.inl ⟨p,(N.finish_zero b z).symm.trans h⟩
  | true =>
    have diff : N.src p ≠ j := by intro e; rw [e,z] at b; cases b
    have no : N.first s p j = false := by simp [first,update,Ne.symm diff,z]
    unfold finish at h
    cases dest : N.destination s p with
    | none => simp [dest,no] at h
    | some d =>
      have eq : d.1 = j := by
        by_cases e : d.1 = j
        · exact e
        · simp [dest,update,Ne.symm e,no] at h
      have wr : N.write d false = true := by simpa [dest,eq,no] using h
      exact Or.inr ⟨rfl,diff,p,d,rfl,by simpa [destination,b] using dest,eq,wr⟩

theorem mark_step {i j} (h : N.Mark W i) (e : N.Imp i j) : N.Mark W j := by
  rcases h with ⟨u,fr,path⟩ | ⟨a,un,sd,path⟩
  · exact Or.inl ⟨u,fr,.step path e⟩
  · exact Or.inr ⟨a,un,sd,.step path e⟩

theorem reach_mark {s : Store J} (h : N.calls.Reach W zero s) :
    ∀ j, s j = true → N.Mark W j := by
  induction h with
  | start => simp [zero]
  | @call s r p ih =>
    intro j hj
    cases z : s j with
    | true => exact ih j z
    | false =>
      rcases N.rule (s := s) (p := p) hj z with fr | ⟨b,e⟩
      · exact Or.inl ⟨j,fr,.refl⟩
      · exact N.mark_step W (ih _ b) e
  | @pause s p t r un st ih =>
    intro j hj
    rcases st with ⟨dest,rfl⟩
    cases z : s j with
    | true => exact ih j z
    | false =>
      have eq := N.first_marker hj z
      subst j
      have sd : N.Seed p :=
        ⟨by simpa [destination,z] using dest, by simpa [first,z] using hj⟩
      exact Or.inr ⟨p,un,sd,.refl⟩

theorem attain_step {i j} (h : N.Attain W i) (e : N.Imp i j) : N.Attain W j := by
  obtain ⟨s,r,b⟩ := h
  cases z : s j with
  | true => exact ⟨s,r,z⟩
  | false =>
    obtain ⟨diff,p,d,srcEq,wireEq,siteEq,writeEq⟩ := e
    have firstEq : N.first s p j = false := by
      simp [first,update,srcEq,Ne.symm diff,z]
    have hdest : N.destination s p = some d := by simp [destination,srcEq,b,wireEq]
    refine ⟨_,.call r p,?_⟩
    change N.finish s p j = true
    simp [finish,hdest,siteEq,firstEq,writeEq]

theorem attain_flow {i j} (h : N.Attain W i) (f : N.Flow i j) : N.Attain W j := by
  induction f with
  | refl => exact h
  | step _ e ih => exact N.attain_step W ih e

theorem attain_seed {p} (un : W p = false) (sd : N.Seed p) :
    N.Attain W (N.src p) := by
  refine ⟨N.first zero p,.pause .start un ⟨sd.1,rfl⟩,?_⟩
  simp [first,zero,sd.2]

/-- Reachability of one noninitial bit is exactly unary graph closure. -/
theorem marker_iff (j : J) : N.Attain W j ↔ N.Mark W j := by
  constructor
  · rintro ⟨s,r,b⟩
    exact N.reach_mark W r j b
  · rintro (⟨i,⟨p,h⟩,path⟩ | ⟨a,un,sd,path⟩)
    · exact N.attain_flow W ⟨_,.call .start p,h⟩ path
    · exact N.attain_flow W (N.attain_seed W un sd) path

def Cross (p q : P) (b : Bool) := p ≠ q ∧ N.wire (N.entry p) b = some (N.entry q)

def Forced (q : P) := ∃ p, N.Cross p q false ∨
  (N.Cross p q true ∧ (N.Unconditional (N.src p) ∨ N.Seed q))

def Edge (a q : P) := ¬N.Seed q ∧ ¬N.Forced a ∧ ¬N.Forced q ∧
  ∃ p, N.Cross p q true ∧ N.Via a (N.src p)

theorem bipartite {a q} (e : N.Edge a q) : N.Seed a ∧ ¬N.Seed q := by
  obtain ⟨notSeed,_,_,_,_,sd,_⟩ := e
  exact ⟨sd,notSeed⟩

omit [DecidableEq J] in
theorem seed_local {p q} (x : N.Cross p q true) (sd : N.Seed q) : N.src p = N.src q := by
  by_cases e : N.src p = N.src q
  · exact e
  · have h := N.remote x.2 (Ne.symm e) false
    rw [sd.1] at h
    cases h

theorem force_at {p q} (ok : N.calls.Safe W zero) (x : N.Cross p q true)
    (r : N.Attain W (N.src p)) : W q = true := by
  obtain ⟨s,h,b⟩ := r
  exact (N.calls.safe_iff W _).mp ok s p q (N.first s p) h
    ⟨by simpa [destination,b] using x.2,rfl⟩ x.1

theorem force {q} (ok : N.calls.Safe W zero) (f : N.Forced q) : W q = true := by
  obtain ⟨p,x|⟨x,h|sd⟩⟩ := f
  · exact (N.calls.safe_iff W _).mp ok zero p q (N.first zero p) .start ⟨x.2,rfl⟩ x.1
  · exact N.force_at W ok x ((N.marker_iff W _).mpr (.inl h))
  · cases e : W q with
    | true => rfl
    | false =>
      have r := N.attain_seed W e sd
      have fail := N.force_at W ok x (by rw [N.seed_local x sd]; exact r)
      simp [e] at fail

theorem safe_iff_cover : N.calls.Safe W zero ↔
    (∀ q, N.Forced q → W q = true) ∧ (∀ a q, N.Edge a q → W a = true ∨ W q = true) := by
  constructor
  · intro ok
    refine ⟨fun q h => N.force W ok h,?_⟩
    rintro a q ⟨_,_,_,p,x,v⟩
    cases u : W a with
    | true => exact Or.inl rfl
    | false => exact Or.inr (N.force_at W ok x ((N.marker_iff W _).mpr (.inr ⟨a,u,v⟩)))
  · rintro ⟨units,pairs⟩
    apply (N.calls.safe_iff W _).mpr
    rintro s p q t r ⟨dest,_⟩ diff
    cases b : s (N.src p) with
    | false => exact units q ⟨p,Or.inl ⟨diff,by simpa [destination,b] using dest⟩⟩
    | true =>
      have x : N.Cross p q true := ⟨diff,by simpa [destination,b] using dest⟩
      rcases N.reach_mark W r _ b with fr | ⟨a,un,v⟩
      · exact units q ⟨p,Or.inr ⟨x,Or.inl fr⟩⟩
      · by_cases fq : N.Forced q
        · exact units q fq
        have fa : ¬N.Forced a := by intro h; have := units a h; simp [un] at this
        have ns : ¬N.Seed q := fun sd => fq ⟨p,Or.inr ⟨x,Or.inr sd⟩⟩
        rcases pairs a q ⟨ns,fa,fq,p,x,v⟩ with bad | good
        · simp [un] at bad
        · exact good
end Binary
end PriorArt.ShortCalls
