import Std
/-! Conditional quasistatic mass-threshold screen for a padded rendezvous.
It is not a dynamic tipping barrel model, nor a measured stock threshold. -/
namespace UMC.Mechanics.ThresholdRendezvous

structure Load where
  control : Bool
  writer : Bool
  pads : Nat
  deriving DecidableEq

def present (b : Bool) (m : Nat) : Nat := if b then m else 0

def mass (c w p : Nat) (s : Load) : Nat :=
  present s.control c + present s.writer w + s.pads*p

def full (n : Nat) (s : Load) : Prop :=
  s.control = true ∧ s.writer = true ∧ s.pads = n

/-- Three maximal proper loads and the smallest full load. If no pads
exist, the third proper-load inequality is unnecessary. -/
structure Screen (n cLo cHi wLo wHi pLo pHi tLo tHi : Nat) : Prop where
  enough : tHi ≤ cLo+wLo+n*pLo
  noControl : wHi+n*pHi < tLo
  noWriter : cHi+n*pHi < tLo
  noPad : 0<n → cHi+wHi+(n-1)*pHi < tLo

theorem full_lower {n c w p : Nat} {s : Load} (h : full n s) :
    mass c w p s = c+w+n*p := by
  rcases h with ⟨hc,hw,hp⟩
  simp [mass,present,hc,hw,hp]

/-- Every proper load fits at least one of the three maximal missing-role
classes. Nonnegative weights make smaller subsets no more dangerous. -/
theorem proper_upper {n c w p t : Nat} {s : Load}
    (hp : s.pads ≤ n) (hn : ¬ full n s)
    (hc : w+n*p<t) (hw : c+n*p<t)
    (hm : 0<n → c+w+(n-1)*p<t) :
    mass c w p s < t := by
  have hmul : s.pads*p ≤ n*p := Nat.mul_le_mul_right p hp
  cases hC : s.control <;> cases hW : s.writer
  · simp [mass,present,hC,hW]
    omega
  · simp [mass,present,hC,hW]
    omega
  · simp [mass,present,hC,hW]
    omega
  · have hmissing : s.pads<n := by
      have hh : s.pads ≠ n := by
        intro he
        exact hn ⟨hC,hW,he⟩
      omega
    have hnpos : 0<n := by omega
    have hb : s.pads ≤ n-1 := by omega
    have hmul' := Nat.mul_le_mul_right p hb
    have hmax := hm hnpos
    simp [mass,present,hC,hW]
    omega

/-- Robust release equivalence, conditional on the load interval and
threshold model. Both the strict exclusion and the inclusive release
inequality matter at exact equality. -/
theorem tipping_iff_full {n cLo cHi wLo wHi pLo pHi tLo tHi m t : Nat}
    {s : Load} (hp : s.pads ≤ n)
    (hlo : mass cLo wLo pLo s ≤ m)
    (hhi : m ≤ mass cHi wHi pHi s)
    (htlo : tLo ≤ t) (hthi : t ≤ tHi)
    (h : Screen n cLo cHi wLo wHi pLo pHi tLo tHi) :
    t ≤ m ↔ full n s := by
  constructor
  · intro ht
    by_cases hf : full n s
    · exact hf
    · have hbad := proper_upper hp hf h.noControl h.noWriter h.noPad
      exfalso
      omega
  · intro hf
    have hel := full_lower (c:=cLo) (w:=wLo) (p:=pLo) hf
    have he := h.enough
    omega

theorem mass_monotone {cLo cHi wLo wHi pLo pHi : Nat}
    (s : Load) (hc : cLo ≤ cHi) (hw : wLo ≤ wHi) (hp : pLo ≤ pHi) :
    mass cLo wLo pLo s ≤ mass cHi wHi pHi s := by
  have hm := Nat.mul_le_mul_left s.pads hp
  cases hC:s.control <;> cases hW:s.writer <;>
    simp [mass,present,hC,hW] <;> omega

/-- Necessity is witnessed by the minimum full load and each maximum
proper load, at the adversarial ends of the threshold interval. -/
theorem screen_necessary {n cLo cHi wLo wHi pLo pHi tLo tHi : Nat}
    (hc : cLo ≤ cHi) (hw : wLo ≤ wHi) (hp : pLo ≤ pHi)
    (ht : tLo ≤ tHi)
    (robust : ∀ (s : Load) (m t : Nat), s.pads ≤ n →
      mass cLo wLo pLo s ≤ m → m ≤ mass cHi wHi pHi s →
      tLo ≤ t → t ≤ tHi → (t ≤ m ↔ full n s)) :
    Screen n cLo cHi wLo wHi pLo pHi tLo tHi := by
  constructor
  · let s : Load := ⟨true,true,n⟩
    have hf : full n s := ⟨rfl,rfl,rfl⟩
    have hh := robust s (mass cLo wLo pLo s) tHi (Nat.le_refl n)
      (Nat.le_refl _) (mass_monotone s hc hw hp) ht (Nat.le_refl _)
    exact (full_lower hf) ▸ hh.mpr hf
  · let s : Load := ⟨false,true,n⟩
    have hh := robust s (mass cHi wHi pHi s) tLo (Nat.le_refl n)
      (mass_monotone s hc hw hp) (Nat.le_refl _) (Nat.le_refl _) ht
    have hnf : ¬ full n s := by simp [full,s]
    have hlt : mass cHi wHi pHi s < tLo := Nat.lt_of_not_ge (fun h => hnf (hh.mp h))
    simpa [mass,present,s] using hlt
  · let s : Load := ⟨true,false,n⟩
    have hh := robust s (mass cHi wHi pHi s) tLo (Nat.le_refl n)
      (mass_monotone s hc hw hp) (Nat.le_refl _) (Nat.le_refl _) ht
    have hnf : ¬ full n s := by simp [full,s]
    have hlt : mass cHi wHi pHi s < tLo := Nat.lt_of_not_ge (fun h => hnf (hh.mp h))
    simpa [mass,present,s] using hlt
  · intro hn
    let s : Load := ⟨true,true,n-1⟩
    have hle : s.pads ≤ n := by simp [s]
    have hh := robust s (mass cHi wHi pHi s) tLo hle
      (mass_monotone s hc hw hp) (Nat.le_refl _) (Nat.le_refl _) ht
    have hnf : ¬ full n s := by simp [full,s]; omega
    have hlt : mass cHi wHi pHi s < tLo := Nat.lt_of_not_ge (fun h => hnf (hh.mp h))
    simpa [mass,present,s] using hlt

theorem screen_iff_robust {n cLo cHi wLo wHi pLo pHi tLo tHi : Nat}
    (hc : cLo ≤ cHi) (hw : wLo ≤ wHi) (hp : pLo ≤ pHi)
    (ht : tLo ≤ tHi) :
    Screen n cLo cHi wLo wHi pLo pHi tLo tHi ↔
    ∀ (s : Load) (m t : Nat), s.pads ≤ n →
      mass cLo wLo pLo s ≤ m → m ≤ mass cHi wHi pHi s →
      tLo ≤ t → t ≤ tHi → (t ≤ m ↔ full n s) := by
  constructor
  · intro h s m t hs hlo hhi htlo hthi
    exact tipping_iff_full hs hlo hhi htlo hthi h
  · exact screen_necessary hc hw hp ht

/-- With distinct admitted roles, the projected two-party rendezvous
cannot be released by padding alone. -/
theorem release_requires_both {n : Nat} {s : Load} (h : full n s) :
    s.control = true ∧ s.writer = true := ⟨h.1,h.2.1⟩

inductive Action where
  | control | writer | pad | release
  deriving DecidableEq

/-- Arrival is accepted once; release clears the abstract occupancy.
Actual routes must implement admission and discharge, not reset data. -/
inductive Step (n : Nat) : Load → Action → Load → Prop
  | control {s} : s.control = false → Step n s .control {s with control:=true}
  | writer {s} : s.writer = false → Step n s .writer {s with writer:=true}
  | pad {s} : s.pads < n → Step n s .pad {s with pads:=s.pads+1}
  | release {s} : full n s → Step n s .release ⟨false,false,0⟩

def project (s : Load) : Bool × Bool := (s.control,s.writer)

inductive TwoStep : (Bool × Bool) → Action → (Bool × Bool) → Prop
  | control (w) : TwoStep (false,w) .control (true,w)
  | writer (c) : TwoStep (c,false) .writer (c,true)
  | pad (c w) : TwoStep (c,w) .pad (c,w)
  | release : TwoStep (true,true) .release (false,false)

/-- Padding is a stutter in the two-party projection; release is valid.
The projected barrier may be ready earlier; liveness is a separate debt. -/
theorem projection_step {n : Nat} {s t : Load} {a : Action}
    (h : Step n s a t) : TwoStep (project s) a (project t) := by
  cases h with
  | control hc => simpa [project,hc] using TwoStep.control s.writer
  | writer hw => simpa [project,hw] using TwoStep.writer s.control
  | pad hp => exact TwoStep.pad s.control s.writer
  | release hf =>
    simpa [project,hf.1,hf.2.1] using TwoStep.release

inductive Run (n : Nat) : Load → List Action → Load → Prop
  | nil (s) : Run n s [] s
  | cons {s t u a as} : Step n s a t → Run n t as u → Run n s (a::as) u

inductive TwoRun : (Bool × Bool) → List Action → (Bool × Bool) → Prop
  | nil (s) : TwoRun s [] s
  | cons {s t u a as} : TwoStep s a t → TwoRun t as u → TwoRun s (a::as) u

/-- Hide padding arrivals in the trace. This is a finite weak trace
refinement over any number of release epochs, not a fairness theorem. -/
def visible : List Action → List Action
  | [] => []
  | .pad::as => visible as
  | a::as => a :: visible as

theorem projection_run {n : Nat} {s t : Load} {as : List Action}
    (h : Run n s as t) : TwoRun (project s) (visible as) (project t) := by
  induction h with
  | nil s => exact TwoRun.nil _
  | cons step rest ih =>
    cases step with
    | control hc => exact TwoRun.cons (projection_step (Step.control (n:=n) hc)) ih
    | writer hw => exact TwoRun.cons (projection_step (Step.writer (n:=n) hw)) ih
    | pad hp => exact ih
    | release hf => exact TwoRun.cons (projection_step (Step.release (n:=n) hf)) ih

theorem capacity_preserved {n : Nat} {s t : Load} {a : Action}
    (hp : s.pads ≤ n) (h : Step n s a t) : t.pads ≤ n := by
  cases h <;> simp_all <;> omega

def missing (n : Nat) (s : Load) : Nat :=
  (if s.control then 0 else 1)+(if s.writer then 0 else 1)+(n-s.pads)

/-- Every accepted non-release arrival decreases the finite debt by one.
This is progress in accepted arrivals, not a bound on physical delay. -/
theorem arrival_decreases_debt {n : Nat} {s t : Load} {a : Action}
    (ha : a ≠ .release) (h : Step n s a t) :
    missing n t + 1 = missing n s := by
  cases h with
  | control hc => simp [missing,hc]; omega
  | writer hw => simp [missing,hw]; omega
  | pad hpad => simp [missing]; omega
  | release hf => exact False.elim (ha rfl)

theorem zero_debt_iff_full {n : Nat} {s : Load} (hp : s.pads≤n) :
    missing n s=0 ↔ full n s := by
  cases hc:s.control <;> cases hw:s.writer <;> simp [missing, full,hc,hw] <;> omega

/-- Counting two tokens without preserving the roles is insufficient. -/
theorem duplicate_control_counterexample :
    let controlMass := 3
    let writerMass := 2
    let threshold := 5
    controlMass+writerMass ≥ threshold ∧ controlMass<threshold ∧
      writerMass<threshold ∧ controlMass+controlMass≥threshold := by decide

#print axioms full_lower
#print axioms proper_upper
#print axioms tipping_iff_full
#print axioms mass_monotone
#print axioms screen_necessary
#print axioms screen_iff_robust
#print axioms release_requires_both
#print axioms projection_step
#print axioms projection_run
#print axioms capacity_preserved
#print axioms arrival_decreases_debt
#print axioms zero_debt_iff_full
#print axioms duplicate_control_counterexample
end UMC.Mechanics.ThresholdRendezvous
