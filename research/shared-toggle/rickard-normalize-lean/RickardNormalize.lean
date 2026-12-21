import FractionPriority

namespace UMC.RickardNormalize

open UMC.FractionPriority (Fraction Reference choose refStep applies)
open UMC.FractionProgram (iter iter_append)

def clear (P : Nat) (hP : 1 < P) : Fraction := ⟨1,P,by decide,by omega⟩

def tagged (P : Nat) (hP : 1 < P) (e : Nat) (f : Fraction) : Fraction :=
  ⟨f.p * P^e,f.q,Nat.mul_pos f.positiveP (Nat.pow_pos (by omega)),f.positiveQ⟩

/-- Start tagging at exponent k+1; preserve the order and multiplicity. -/
def taggedTail (P : Nat) (hP : 1 < P) (k : Nat) : List Fraction → List Fraction
  | [] => []
  | f :: fs => tagged P hP (k+1) f :: taggedTail P hP (k+1) fs

def normalize (P : Nat) (hP : 1 < P) (fs : List Fraction) : List Fraction :=
  clear P hP :: taggedTail P hP 0 fs

def Fresh (P : Nat) (fs : List Fraction) : Prop :=
  ∀ f ∈ fs, P.Coprime f.p ∧ P.Coprime f.q

theorem sameApplicability {P : Nat} (hP : 1 < P) (e x : Nat) (f : Fraction)
    (denom : P.Coprime f.q) : applies (tagged P hP e f) x ↔ applies f x := by
  change (x*(f.p*P^e)) % f.q = 0 ↔ (x*f.p) % f.q = 0
  rw [← Nat.mul_assoc]
  constructor
  · intro h
    have d := Nat.dvd_iff_mod_eq_zero.mpr h
    have cop := denom.symm.pow_right e
    exact Nat.dvd_iff_mod_eq_zero.mp (cop.dvd_of_dvd_mul_right d)
  · intro h
    exact Nat.dvd_iff_mod_eq_zero.mp (Nat.dvd_mul_right_of_dvd (Nat.dvd_iff_mod_eq_zero.mpr h) _)

theorem sameQuotient {P : Nat} (hP : 1 < P) (e x : Nat) (f : Fraction)
    (yes : applies f x) : x * (tagged P hP e f).p / f.q = (x*f.p/f.q) * P^e := by
  have factor : f.q * (x*f.p/f.q) = x*f.p :=
    Nat.mul_div_cancel' (Nat.dvd_iff_mod_eq_zero.mpr yes)
  change (x*(f.p*P^e))/f.q = _
  rw [← Nat.mul_assoc]
  calc
    (x*f.p * P^e)/f.q = (f.q * (x*f.p/f.q) * P^e)/f.q :=
      congrArg (fun n => n*P^e/f.q) factor.symm
    _ = _ := by rw [Nat.mul_assoc,Nat.mul_div_cancel_left _ f.positiveQ]

theorem chosenFresh {P x k : Nat} {fs : List Fraction} (fresh : Fresh P fs)
    (clean : P.Coprime x) {i y : Nat} (chosen : choose x k fs = some (i,y)) : P.Coprime y := by
  induction fs generalizing k with
  | nil => simp [choose] at chosen
  | cons f fs ih =>
    by_cases enabled : applies f x
    · simp [choose,enabled] at chosen
      obtain ⟨_,rfl⟩ := chosen
      have both := clean.mul_right (fresh f (by simp)).1
      apply both.coprime_dvd_right
      exact Nat.div_dvd_of_dvd (Nat.dvd_iff_mod_eq_zero.mpr enabled)
    · exact ih (fun g mem => fresh g (by simp [mem])) (by simpa [choose,enabled] using chosen)

theorem chooseTagged {P : Nat} (hP : 1 < P) (x k : Nat) (fs : List Fraction)
    (fresh : Fresh P fs) :
    choose x (k+1) (taggedTail P hP k fs) =
      (choose x k fs).map (fun (i,y) => (i+1,y*P^(i+1))) := by
  induction fs generalizing k with
  | nil => rfl
  | cons f fs ih =>
    have denom := (fresh f (by simp)).2
    by_cases yes : applies f x
    · have ht := (sameApplicability hP (k+1) x f denom).mpr yes
      simp [taggedTail,choose,yes,ht]
      exact sameQuotient hP (k+1) x f yes
    · have ht : ¬ applies (tagged P hP (k+1) f) x := fun h => yes ((sameApplicability hP (k+1) x f denom).mp h)
      simp only [taggedTail,choose,ht,yes,if_false]
      exact ih (k+1) (fun g mem => fresh g (by simp [mem]))

theorem cannotClear {P x : Nat} (hP : 1 < P) (clean : P.Coprime x) :
    ¬ applies (clear P hP) x := by
  intro enabled
  have dvd : P ∣ x := Nat.dvd_iff_mod_eq_zero.mpr (by simpa [applies,clear] using enabled)
  have one : P ∣ 1 := clean ▸ Nat.dvd_gcd (Nat.dvd_refl P) dvd
  have eq := Nat.dvd_one.mp one
  omega

theorem chooseClean {P x : Nat} (hP : 1 < P) (fs : List Fraction)
    (fresh : Fresh P fs) (clean : P.Coprime x) :
    choose x 0 (normalize P hP fs) =
      (choose x 0 fs).map (fun (i,y) => (i+1,y*P^(i+1))) := by
  simp only [normalize,choose,cannotClear hP clean,if_false]
  exact chooseTagged hP x 0 fs fresh

theorem clearStep {P : Nat} (hP : 1 < P) (fs : List Fraction) (y k : Nat) :
    refStep (normalize P hP fs) (.ready (y*P^(k+1))) = .ready (y*P^k) := by
  have exactDiv : (y*P^(k+1))/P = y*P^k := by
    rw [Nat.pow_succ,← Nat.mul_assoc,Nat.mul_div_cancel _ (by omega : 0 < P)]
  have tagPresent : applies (clear P hP) (y*P^(k+1)) := by
    simp [applies,clear,Nat.pow_succ,← Nat.mul_assoc]
  simp only [refStep,normalize,choose,tagPresent,if_true]
  simp only [clear,Nat.mul_one,exactDiv]

theorem clearPrefix {P : Nat} (hP : 1 < P) (fs : List Fraction) (y j k : Nat) :
    iter (refStep (normalize P hP fs)) j (.ready (y*P^(k+j))) = .ready (y*P^k) := by
  induction j with
  | zero => rfl
  | succ j ih => simpa only [iter, Nat.add_succ,clearStep] using ih

theorem macroStep {P x i y : Nat} (hP : 1 < P) (fs : List Fraction)
    (fresh : Fresh P fs) (clean : P.Coprime x)
    (selected : choose x 0 fs = some (i,y)) :
    ∀ j ≤ i+1, iter (refStep (normalize P hP fs)) (j+1) (.ready x) =
      .ready (y*P^(i+1-j)) := by
  intro j bound
  have enter : refStep (normalize P hP fs) (.ready x) = .ready (y*P^(i+1)) := by
    simp [refStep,chooseClean hP fs fresh clean,selected]
  have eq : i+1-j+j = i+1 := by omega
  rw [iter,enter]
  have path := clearPrefix hP fs y j (i+1-j)
  rw [eq] at path
  exact path

theorem haltsAtClean {P x : Nat} (hP : 1 < P) (fs : List Fraction)
    (fresh : Fresh P fs) (clean : P.Coprime x) :
    refStep (normalize P hP fs) (.ready x) = .halt x ↔ choose x 0 fs = none := by
  cases h : choose x 0 fs with
  | none => simp [refStep,chooseClean hP fs fresh clean,h]
  | some val => cases val <;> simp [refStep,chooseClean hP fs fresh clean,h]

theorem macroReturn {P x i y : Nat} (hP : 1 < P) (fs : List Fraction)
    (fresh : Fresh P fs) (clean : P.Coprime x)
    (selected : choose x 0 fs = some (i,y)) :
    iter (refStep (normalize P hP fs)) (i+1+1) (.ready x) = .ready y := by
  simpa using macroStep hP fs fresh clean selected (i+1) (by omega)

theorem simulatesHalt {P x y : Nat} (hP : 1 < P) (fs : List Fraction)
    (fresh : Fresh P fs) (clean : P.Coprime x) {n : Nat}
    (halts : iter (refStep fs) n (.ready x) = .halt y) :
    ∃ m, iter (refStep (normalize P hP fs)) m (.ready x) = .halt y := by
  induction n generalizing x with
  | zero => simp [iter] at halts
  | succ n ih =>
    cases hit : choose x 0 fs with
    | none =>
      have same : iter (refStep fs) n (.halt x) = .halt x :=
        UMC.FractionProgram.stays (refStep fs) (.halt x) rfl n
      have xy : x = y := by simpa [iter,refStep,hit,same] using halts
      subst y
      exact ⟨1,(haltsAtClean hP fs fresh clean).mpr hit⟩
    | some pair =>
      obtain ⟨i,z⟩ := pair
      have run : iter (refStep fs) n (.ready z) = .halt y := by
        simpa [iter,refStep,hit] using halts
      obtain ⟨m,tail⟩ := ih (chosenFresh fresh clean hit) run
      exact ⟨i+1+1+m, by rw [iter_append,macroReturn hP fs fresh clean hit,tail]⟩

theorem reflectsHalt {P x y : Nat} (hP : 1 < P) (fs : List Fraction)
    (fresh : Fresh P fs) (clean : P.Coprime x) {n : Nat}
    (halts : iter (refStep (normalize P hP fs)) n (.ready x) = .halt y) :
    ∃ m, iter (refStep fs) m (.ready x) = .halt y := by
  induction n using Nat.strongRecOn generalizing x with
  | ind n ih =>
    cases hit : choose x 0 fs with
    | none =>
      cases n with
      | zero => simp [iter] at halts
      | succ n =>
        have fixed : refStep (normalize P hP fs) (.halt x) = .halt x := rfl
        have same : iter (refStep (normalize P hP fs)) n (.halt x) = .halt x :=
          UMC.FractionProgram.stays _ _ fixed n
        have first := (haltsAtClean hP fs fresh clean).mpr hit
        have xy : x = y := by simpa [iter,first,same] using halts
        subst y
        exact ⟨1, by simp [iter,refStep,hit]⟩
    | some pair =>
      obtain ⟨i,z⟩ := pair
      have long : i+1+1 ≤ n := by
        by_cases ok : i+1+1 ≤ n
        · exact ok
        · cases n with
          | zero => simp [iter] at halts
          | succ j =>
            have internal := macroStep hP fs fresh clean hit j (by omega)
            rw [internal] at halts
            contradiction
      have eq : n = (i+1+1)+(n-(i+1+1)) := by omega
      rw [eq,iter_append,macroReturn hP fs fresh clean hit] at halts
      obtain ⟨m,tail⟩ := ih (n-(i+1+1)) (by omega) (chosenFresh fresh clean hit) halts
      exact ⟨m+1,by simpa [iter,refStep,hit] using tail⟩

theorem haltIff {P x y : Nat} (hP : 1 < P) (fs : List Fraction)
    (fresh : Fresh P fs) (clean : P.Coprime x) :
    (∃ n, iter (refStep (normalize P hP fs)) n (.ready x) = .halt y) ↔
    (∃ m, iter (refStep fs) m (.ready x) = .halt y) := by
  constructor
  · rintro ⟨_,h⟩; exact reflectsHalt hP fs fresh clean h
  · rintro ⟨_,h⟩; exact simulatesHalt hP fs fresh clean h

def Less (f g : Fraction) : Prop := f.p*g.q < g.p*f.q

/-- Cross-multiplied strict increasing order, expressed at adjacent pairs. -/
def Increasing : List Fraction → Prop
  | [] | [_] => True
  | f :: g :: fs => Less f g ∧ Increasing (g :: fs)

def RatioBound (P : Nat) (fs : List Fraction) : Prop :=
  ∀ f ∈ fs, ∀ g ∈ fs, f.p*g.q < P*(g.p*f.q)

theorem tagLess {P : Nat} (hP : 1 < P) (e : Nat) {f g : Fraction}
    (bound : f.p*g.q < P*(g.p*f.q)) :
    Less (tagged P hP e f) (tagged P hP (e+1) g) := by
  have positive : 0 < P^e := Nat.pow_pos (by omega)
  have h := Nat.mul_lt_mul_of_pos_right bound positive
  unfold Less
  change f.p*P^e*g.q < g.p*P^(e+1)*f.q
  rw [Nat.pow_succ]
  calc
    f.p*P^e*g.q = (f.p*g.q)*P^e := by ac_rfl
    _ < (P*(g.p*f.q))*P^e := h
    _ = g.p*(P^e*P)*f.q := by ac_rfl

theorem tailIncreases {P : Nat} (hP : 1 < P) (k : Nat) (fs : List Fraction)
    (bound : RatioBound P fs) : Increasing (taggedTail P hP k fs) := by
  induction fs generalizing k with
  | nil => trivial
  | cons f rest ih =>
    cases rest with
    | nil => trivial
    | cons g fs =>
      refine ⟨tagLess hP (k+1) (bound f (by simp) g (by simp)),?_⟩
      exact ih (k+1) (fun u hu v hv => bound u (by simp [hu]) v (by simp [hv]))

theorem monotone {P : Nat} (hP : 1 < P) (fs : List Fraction)
    (ratio : RatioBound P fs) (initial : ∀ f ∈ fs, f.q < f.p*P) :
    Increasing (normalize P hP fs) := by
  cases fs with
  | nil => trivial
  | cons f fs =>
    refine ⟨?_,tailIncreases hP 0 (f::fs) ratio⟩
    have stronger := initial f (by simp)
    change 1*f.q < (f.p*P^1)*P
    simp only [Nat.one_mul,Nat.pow_one]
    have grow : f.p*P ≤ (f.p*P)*P := by
      simpa only [Nat.mul_one] using Nat.mul_le_mul_left (f.p*P) (show 1 ≤ P by omega)
    exact Nat.lt_of_lt_of_le stronger grow

theorem lessTrans {f g h : Fraction} (left : Less f g) (right : Less g h) : Less f h := by
  have l := Nat.mul_lt_mul_of_pos_right left h.positiveQ
  have r := Nat.mul_lt_mul_of_pos_right right f.positiveQ
  have crossed : (f.p*h.q)*g.q < (h.p*f.q)*g.q :=
    calc
      (f.p*h.q)*g.q = (f.p*g.q)*h.q := by ac_rfl
      _ < (g.p*f.q)*h.q := l
      _ = (g.p*h.q)*f.q := by ac_rfl
      _ < (h.p*g.q)*f.q := r
      _ = (h.p*f.q)*g.q := by ac_rfl
  unfold Less
  by_cases ok : f.p*h.q < h.p*f.q
  · exact ok
  · have rev := Nat.mul_le_mul_right g.q (Nat.le_of_not_gt ok)
    omega

theorem pairwise {fs : List Fraction} (inc : Increasing fs) : List.Pairwise Less fs := by
  induction fs with
  | nil => exact .nil
  | cons f rest ih =>
    cases rest with
    | nil => simp
    | cons g fs =>
      obtain ⟨fg,tail⟩ := inc
      have p := ih tail
      have next := List.pairwise_cons.mp p
      apply List.pairwise_cons.mpr
      refine ⟨?_,p⟩
      intro h mem
      rcases List.mem_cons.mp mem with rfl | later
      · exact fg
      · exact lessTrans fg (next.1 h later)

def coefficients : List Fraction → Nat
  | [] => 1
  | f::fs => (f.p*f.q)*coefficients fs

theorem positiveCoefficients (fs : List Fraction) : 0 < coefficients fs := by
  induction fs with
  | nil => decide
  | cons f fs ih => exact Nat.mul_pos (Nat.mul_pos f.positiveP f.positiveQ) ih

theorem dividesCoefficients (fs : List Fraction) (f : Fraction) (mem : f ∈ fs) :
    f.p ∣ coefficients fs ∧ f.q ∣ coefficients fs := by
  induction fs with
  | nil => simp at mem
  | cons g fs ih =>
    rw [List.mem_cons] at mem
    rcases mem with rfl | there
    · exact ⟨⟨f.q*coefficients fs,by simp [coefficients,Nat.mul_assoc]⟩,
        ⟨f.p*coefficients fs,by simp [coefficients]; ac_rfl⟩⟩
    · obtain ⟨⟨u,hu⟩, ⟨v,hv⟩⟩ := ih there
      exact ⟨⟨(g.p*g.q)*u,by simp [coefficients,hu]; ac_rfl⟩,
        ⟨(g.p*g.q)*v,by simp [coefficients,hv]; ac_rfl⟩⟩

theorem coprimeSuccessor {n a : Nat} (h : a ∣ n) : (n+1).Coprime a := by
  change Nat.gcd (n+1) a = 1
  apply Nat.dvd_one.mp
  have top := Nat.gcd_dvd_left (n+1) a
  have low := Nat.dvd_trans (Nat.gcd_dvd_right (n+1) a) h
  have d := Nat.dvd_sub top low
  simpa using d

/-- Unlike the published choice of a fresh prime, this explicit
    coprime (possibly composite) tag needs only elementary arithmetic.
    Pick it once for an entire initial prime-support base. -/
def factor (base : Nat) (fs : List Fraction) :=
  (coefficients fs * coefficients fs + 1) * (base * coefficients fs) + 1

theorem factorConditions {base : Nat} (pos : 0 < base) (fs : List Fraction) :
    1 < factor base fs ∧ (factor base fs).Coprime base ∧ Fresh (factor base fs) fs ∧
      RatioBound (factor base fs) fs ∧ (∀ f ∈ fs, f.q < f.p*factor base fs) := by
  let C := coefficients fs
  have positive : 0 < C := positiveCoefficients fs
  have big : C*C < factor base fs := by
    have prod : 1 ≤ base*C := Nat.mul_pos pos positive
    have atLeast := Nat.mul_le_mul_left (C*C+1) prod
    unfold factor
    change C*C < (C*C+1)*(base*C)+1
    simp only [Nat.mul_one] at atLeast
    omega
  have Cbound : C ≤ C*C := by
    simpa using Nat.mul_le_mul_left C positive
  have clean {a : Nat} (hd : a ∣ base*C) : (factor base fs).Coprime a := by
    apply coprimeSuccessor
    obtain ⟨k,hk⟩ := hd
    exact ⟨(C*C+1)*k,by rw [hk]; ac_rfl⟩
  refine ⟨by omega,clean ⟨C,rfl⟩,?_,?_,?_⟩
  · intro f hf
    obtain ⟨⟨u,hu⟩,⟨v,hv⟩⟩ := dividesCoefficients fs f hf
    exact ⟨clean ⟨base*u,by change base * coefficients fs = _; rw [hu]; ac_rfl⟩,
      clean ⟨base*v,by change base * coefficients fs = _; rw [hv]; ac_rfl⟩⟩
  · intro f hf g hg
    have fp := Nat.le_of_dvd positive (dividesCoefficients fs f hf).1
    have gq := Nat.le_of_dvd positive (dividesCoefficients fs g hg).2
    have small : f.p*g.q ≤ C*C := Nat.mul_le_mul fp gq
    have one : 1 ≤ g.p*f.q := Nat.mul_pos g.positiveP f.positiveQ
    have larger : factor base fs ≤ factor base fs*(g.p*f.q) := by
      simpa using Nat.mul_le_mul_left (factor base fs) one
    exact Nat.lt_of_le_of_lt small (Nat.lt_of_lt_of_le big larger)
  · intro f hf
    have fq := Nat.le_of_dvd positive (dividesCoefficients fs f hf).2
    have grow : factor base fs ≤ f.p*factor base fs := by
      simpa using Nat.mul_le_mul_right (factor base fs) f.positiveP
    exact Nat.lt_of_le_of_lt (Nat.le_trans fq Cbound) (Nat.lt_of_lt_of_le big grow)

/-- One program per source list and base, independent of the exponent
    used for its actual canonical input. In particular base=2 handles
    all encoded inputs 2^(2^n). -/
theorem normalizePowers {base : Nat} (pos : 0 < base) (fs : List Fraction) :
    ∃ (P : Nat) (hP : 1 < P), Increasing (normalize P hP fs) ∧
      ∀ e y,
        (∃ n, iter (refStep (normalize P hP fs)) n (.ready (base^e)) = .halt y) ↔
        (∃ m, iter (refStep fs) m (.ready (base^e)) = .halt y) := by
  obtain ⟨gt,coprime,fresh,ratio,initial⟩ := factorConditions pos fs
  exact ⟨factor base fs,gt,monotone gt fs ratio initial,
    fun e _ => haltIff gt fs fresh (coprime.pow_right e)⟩

private def priorityFixture : List Fraction := [⟨3,2,by decide,by decide⟩,⟨1,2,by decide,by decide⟩]

-- Both original rules apply to 2, but the earlier 3/2 must win despite
-- the second ratio being smaller. At 3 both original rules reject.
example : iter (refStep priorityFixture) 2 (.ready 2) = .halt 3 := by decide
example : iter (refStep (normalize 7 (by decide) priorityFixture)) 1 (.ready 2) = .ready 21 := by decide
example : iter (refStep (normalize 7 (by decide) priorityFixture)) 3 (.ready 2) = .halt 3 := by decide
private def secondFixture : List Fraction := [⟨3,2,by decide,by decide⟩,⟨1,5,by decide,by decide⟩]

-- Rule index 1 multiplies by 11², then each clear consumes one factor.
example : iter (refStep (normalize 11 (by decide) secondFixture)) 1 (.ready 5) = .ready 121 := by decide
example : iter (refStep (normalize 11 (by decide) secondFixture)) 2 (.ready 5) = .ready 11 := by decide
example : iter (refStep (normalize 11 (by decide) secondFixture)) 3 (.ready 5) = .ready 1 := by decide
example : iter (refStep (normalize 11 (by decide) secondFixture)) 4 (.ready 5) = .halt 1 := by decide

-- Dirty external starts are specifically excluded.
example : refStep (normalize 7 (by decide) []) (.ready 7) = .ready 1 := by decide

#print axioms chooseClean
#print axioms chosenFresh
#print axioms macroStep
#print axioms haltsAtClean
#print axioms haltIff
#print axioms monotone
#print axioms factorConditions
#print axioms normalizePowers
#print axioms pairwise

end UMC.RickardNormalize
