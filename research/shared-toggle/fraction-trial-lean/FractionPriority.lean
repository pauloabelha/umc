import FractionTrial

namespace UMC.FractionPriority

open UMC.FractionProgram (iter iter_append)

structure Fraction where
  p : Nat
  q : Nat
  positiveP : 0 < p
  positiveQ : 0 < q

inductive State where
  | ready (i a b : Nat)
  | active (i : Nat) (c : UMC.FractionProgram.C)
  | halt (a b : Nat)
  | fault (a b : Nat)

def step (P : List Fraction) : State → State
  | .ready i a b =>
    match P[i]? with
    | none => .halt a b
    | some _ => .active i (.mul ⟨.eat, a, b⟩)
  | .active i c =>
    match c with
    | .hit a b => .ready 0 a b
    | .miss a b => .ready (i+1) a b
    | .fault a b => .fault a b
    | _ =>
      match P[i]? with
      | none => .active i c
      | some f => .active i (UMC.FractionProgram.step f.p f.q c)
  | s => s

def isPublic : State → Prop
  | .ready 0 _ _ | .halt _ _ | .fault _ _ => True
  | _ => False

def selectedHit : State → Prop
  | .active _ (.hit _ _) => True
  | _ => False

def noEarlier (P : List Fraction) (s : State) (n : Nat) : Prop :=
  ∀ k, 0 < k → k < n → ¬isPublic (iter (step P) k s) ∧ ¬selectedHit (iter (step P) k s)

theorem nextActive (P : List Fraction) (i : Nat) (f : Fraction) (c : UMC.FractionProgram.C)
    (hi : P[i]? = some f) (hc : ¬UMC.FractionProgram.terminal c) :
    step P (.active i c) = .active i (UMC.FractionProgram.step f.p f.q c) := by
  cases c <;> simp_all [step, UMC.FractionProgram.terminal]

theorem liftActive (P : List Fraction) (i : Nat) (f : Fraction) (c : UMC.FractionProgram.C)
    (hi : P[i]? = some f) (n : Nat)
    (hc : ∀ j < n, ¬UMC.FractionProgram.terminal (iter (UMC.FractionProgram.step f.p f.q) j c)) :
    iter (step P) n (.active i c) =
      .active i (iter (UMC.FractionProgram.step f.p f.q) n c) := by
  induction n with
  | zero => rfl
  | succ n ih =>
    rw [iter_append (step P) n 1, iter_append (UMC.FractionProgram.step f.p f.q) n 1,
      ih (fun j hj => hc j (by omega))]
    exact nextActive P i f _ hi (hc n (by omega))

theorem beginTrial (P : List Fraction) (i x : Nat) (f : Fraction) (hi : P[i]? = some f) (n : Nat) :
    iter (step P) (n+1) (.ready i x 0) =
      iter (step P) n (.active i (UMC.FractionProgram.start x)) := by
  simp [iter, step, hi, UMC.FractionProgram.start]

def applies (f : Fraction) (x : Nat) : Prop := (x*f.p) % f.q = 0
instance (f : Fraction) (x : Nat) : Decidable (applies f x) := inferInstanceAs
  (Decidable ((x*f.p) % f.q = 0))

theorem oneTrial (P : List Fraction) (i x : Nat) (f : Fraction) (hi : P[i]? = some f) :
    ∃ n, 0 < n ∧ noEarlier P (.ready i x 0) n ∧
      (if applies f x then
        iter (step P) n (.ready i x 0) = .active i (.hit ((x*f.p)/f.q) 0)
      else iter (step P) n (.ready i x 0) = .active i (.miss x 0)) := by
  obtain ⟨t, _, ht, he⟩ := UMC.FractionProgram.allInputs f.p f.q x f.positiveP f.positiveQ
  refine ⟨t+1, by omega, ?_, ?_⟩
  · intro j hj0 hj
    let k := j-1
    have hkj : j=k+1 := by dsimp [k]; omega
    have hkt : k < t := by omega
    rw [hkj, beginTrial P i x f hi,
      liftActive P i f (UMC.FractionProgram.start x) hi k (fun m hm => ht m (by omega))]
    refine ⟨by simp [isPublic], ?_⟩
    have notTerm := ht k hkt
    cases h : iter (UMC.FractionProgram.step f.p f.q) k (UMC.FractionProgram.start x) <;>
      simp_all [UMC.FractionProgram.terminal, selectedHit]
  · rw [beginTrial P i x f hi, liftActive P i f (UMC.FractionProgram.start x) hi t ht, he]
    by_cases h : (x*f.p) % f.q = 0 <;> simp [applies, h]


theorem noEarlierAppend (P : List Fraction) (s mid : State) (n m : Nat)
    (hm : iter (step P) n s = mid)
    (hmid : ¬isPublic mid ∧ ¬selectedHit mid)
    (hn : noEarlier P s n) (ht : noEarlier P mid m) :
    noEarlier P s (n+m) := by
  intro k hk0 hkt
  by_cases h : k < n
  · exact hn k hk0 h
  · by_cases he : k = n
    · rwa [he, hm]
    · have hdiff : 0 < k-n := by omega
      have hbound : k-n < m := by omega
      rw [show k=n+(k-n) by omega, iter_append, hm]
      exact ht _ hdiff hbound

theorem oneWire (P : List Fraction) (s : State) : noEarlier P s 1 := by
  intro k hk0 hk1
  omega

/-- Return the index and quotient of the first enabled rule; arithmetic appears only here, not in step. -/
def choose (x i : Nat) : List Fraction → Option (Nat × Nat)
  | [] => none
  | f :: fs => if applies f x then some (i, (x*f.p)/f.q) else choose x (i+1) fs

def decision (x : Nat) : Option (Nat × Nat) → State
  | none => .halt x 0
  | some (i,y) => .active i (.hit y 0)

theorem scanToDecision (P fs pre : List Fraction) (hP : P = pre ++ fs) (x : Nat) :
    ∃ n, 0 < n ∧ noEarlier P (.ready pre.length x 0) n ∧
      iter (step P) n (.ready pre.length x 0) = decision x (choose x pre.length fs) := by
  induction fs generalizing pre with
  | nil =>
    have hi : P[pre.length]? = none := by simp [hP]
    refine ⟨1, by decide, oneWire P _, ?_⟩
    simp [iter, step, hi, decision, choose]
  | cons f fs ih =>
    have hi : P[pre.length]? = some f := by
      rw [hP, List.getElem?_append_right (by omega)]
      simp
    obtain ⟨n, hn, htime, htrial⟩ := oneTrial P pre.length x f hi
    by_cases h : applies f x
    · refine ⟨n, hn, htime, ?_⟩
      simpa [h, decision, choose] using htrial
    · have missAt : iter (step P) n (.ready pre.length x 0) = .active pre.length (.miss x 0) := by
        simpa [h] using htrial
      have mid : iter (step P) (n+1) (.ready pre.length x 0) = .ready (pre.length+1) x 0 := by
        rw [iter_append, missAt]
        rfl
      have htime' : noEarlier P (.ready pre.length x 0) (n+1) :=
        noEarlierAppend P _ _ n 1 missAt (by simp [isPublic, selectedHit]) htime (oneWire P _)
      obtain ⟨m, hm, hprev, htail⟩ := ih (pre ++ [f]) (by simpa [List.append_assoc] using hP)
      have hprev' : noEarlier P (.ready (pre.length+1) x 0) m := by simpa using hprev
      refine ⟨(n+1)+m, by omega, ?_, ?_⟩
      · exact noEarlierAppend P _ _ (n+1) m mid (by simp [isPublic, selectedHit]) htime' hprev'
      · rw [iter_append, mid]
        simpa [choose, h] using htail


theorem chooseFirst (fs : List Fraction) (x i j y : Nat) (h : choose x i fs = some (j,y)) :
    ∃ d f, j=i+d ∧ fs[d]? = some f ∧ applies f x ∧ y=(x*f.p)/f.q ∧
      ∀ k < d, ∀ g, fs[k]? = some g → ¬applies g x := by
  induction fs generalizing i with
  | nil => simp [choose] at h
  | cons f fs ih =>
    by_cases hf : applies f x
    · simp [choose, hf] at h
      obtain ⟨hj,hy⟩ := h
      refine ⟨0,f,by omega,rfl,hf,hy.symm,?_⟩
      intro k hk
      omega
    · have hh : choose x (i+1) fs = some (j,y) := by simpa [choose, hf] using h
      obtain ⟨d,g,hj,hg,hg1,hy,hpre⟩ := ih (i+1) hh
      refine ⟨d+1,g,by omega,hg,hg1,hy,?_⟩
      intro k hk w hw
      cases k with
      | zero =>
        simp at hw
        simpa [← hw] using hf
      | succ k => exact hpre k (by omega) w hw

theorem chooseNone (fs : List Fraction) (x i : Nat) :
    choose x i fs = none ↔ ∀ f ∈ fs, ¬applies f x := by
  induction fs generalizing i with
  | nil => simp [choose]
  | cons f fs ih =>
    by_cases hf : applies f x
    · simp [choose, hf]
    · simp [choose, hf, ih]

inductive Reference where
  | ready (x : Nat) | halt (x : Nat)
  deriving DecidableEq, Repr

/-- Independent arithmetic interpreter, used only for comparison. -/
def refStep (P : List Fraction) : Reference → Reference
  | .ready x =>
    match choose x 0 P with
    | none => .halt x
    | some (_, y) => .ready y
  | s => s

def encode : Reference → State
  | .ready x => .ready 0 x 0
  | .halt x => .halt x 0

theorem cycle (P : List Fraction) (x : Nat) :
    ∃ n, 0 < n ∧ (∀ k, 0 < k → k < n → ¬isPublic (iter (step P) k (.ready 0 x 0))) ∧
      iter (step P) n (.ready 0 x 0) = encode (refStep P (.ready x)) := by
  obtain ⟨n, hn, htime, he⟩ := scanToDecision P P [] rfl x
  change noEarlier P (.ready 0 x 0) n at htime
  change iter (step P) n (.ready 0 x 0) = decision x (choose x 0 P) at he
  cases h : choose x 0 P with
  | none =>
    refine ⟨n,hn,fun k h0 hk => (htime k h0 hk).1,?_⟩
    simpa [refStep, h, decision, encode] using he
  | some hit =>
    obtain ⟨i,y⟩ := hit
    rw [h] at he
    refine ⟨n+1,by omega,?_,?_⟩
    · intro k h0 hk
      by_cases ht : k < n
      · exact (htime k h0 ht).1
      · rw [show k=n by omega, he]
        simp [decision, isPublic]
    · rw [iter_append, he]
      simp [decision, refStep, h, encode, iter, step]

theorem finiteRun (P : List Fraction) (m : Nat) (c : Reference) :
    ∃ n, iter (step P) n (encode c) = encode (iter (refStep P) m c) := by
  induction m generalizing c with
  | zero => exact ⟨0,rfl⟩
  | succ m ih =>
    cases c with
    | halt x =>
      have h := ih (.halt x)
      simpa [iter, refStep] using h
    | ready x =>
      obtain ⟨n, _, _, hn⟩ := cycle P x
      obtain ⟨t, ht⟩ := ih (refStep P (.ready x))
      refine ⟨n+t, ?_⟩
      rw [iter_append]
      change iter (step P) t (iter (step P) n (.ready 0 x 0)) = _
      rw [hn]
      exact ht


/-- Reflect a public target halt, including the exact retained result and zero scratch. -/
theorem haltReflect (P : List Fraction) (fuel x y b : Nat)
    (h : iter (step P) fuel (.ready 0 x 0) = .halt y b) :
    ∃ m, b=0 ∧ iter (refStep P) m (.ready x) = .halt y := by
  induction fuel using Nat.strongRecOn generalizing x with
  | ind fuel ih =>
    have hpos : 0 < fuel := by
      cases fuel with
      | zero => simp [iter] at h
      | succ f => omega
    obtain ⟨n, hn, hno, hc⟩ := cycle P x
    have hle : n ≤ fuel := by
      by_cases hbad : fuel < n
      · exact False.elim (hno fuel hpos hbad (by simp [h, isPublic]))
      · omega
    rw [show fuel=n+(fuel-n) by omega, iter_append, hc] at h
    cases hs : refStep P (.ready x) with
    | halt z =>
      simp only [encode, hs] at h
      rw [UMC.FractionProgram.stays (step P) (.halt z 0) rfl] at h
      have e : z=y ∧ 0=b := by injection h with e1 e2; exact ⟨e1,e2⟩
      refine ⟨1,e.2.symm,?_⟩
      simp [iter, hs, e.1]
    | ready z =>
      simp only [encode, hs] at h
      obtain ⟨m, hb, hm⟩ := ih (fuel-n) (by omega) z h
      exact ⟨m+1,hb,by simpa [iter, hs] using hm⟩

theorem haltIff (P : List Fraction) (x y : Nat) :
    (∃ ticks, iter (step P) ticks (.ready 0 x 0) = .halt y 0) ↔
    (∃ m, iter (refStep P) m (.ready x) = .halt y) := by
  constructor
  · rintro ⟨ticks, ht⟩
    obtain ⟨m, _, hm⟩ := haltReflect P ticks x y 0 ht
    exact ⟨m,hm⟩
  · rintro ⟨m, hm⟩
    obtain ⟨ticks, ht⟩ := finiteRun P m (.ready x)
    exact ⟨ticks, by simpa [encode, hm] using ht⟩

def witnessTable : List Fraction :=
  [⟨2,3,by decide,by decide⟩, ⟨3,2,by decide,by decide⟩]

-- Both apply to 6; choose the earlier physical rule even though the second output would differ.
example : iter (step witnessTable) 40 (.ready 0 6 0) = .ready 0 4 0 := rfl
-- The first fails at 4; the second applies and returns to index 0.
example : iter (step witnessTable) 94 (.ready 0 4 0) = .ready 0 6 0 := rfl
-- Neither applies to 1; no reset or output erasure.
example : iter (step witnessTable) 47 (.ready 0 1 0) = .halt 1 0 := rfl

#print axioms haltIff
#print axioms scanToDecision
#print axioms chooseFirst
#print axioms cycle
#print axioms finiteRun

end UMC.FractionPriority
