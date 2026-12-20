import FractionCM2Result

namespace UMC.Polygame
open UMC
open UMC.FractionProgram (iter)

private def f (p q : Nat) (hp : 0 < p := by decide) (hq : 0 < q := by decide) :
    FractionPriority.Fraction := ⟨p,q,hp,hq⟩

/-- Conway 1987, Theorem 3: preserve priority and the literal duplicate 37/31. -/
def table : List FractionPriority.Fraction :=
 [f 583 559, f 629 551, f 437 527, f 82 517, f 615 329, f 371 129, f 1 115, f 53 86, f 43 53, f 23 47, f 341 46,
  f 41 43, f 47 41, f 29 37, f 37 31, f 37 31, f 299 29, f 47 23,
  f 161 15, f 527 19, f 159 7, f 1 17, f 1 13, f 1 3]

def value (m : Nat) : Nat := 2 ^ (2 ^ m)
def catalogueInput (c n : Nat) : Nat := c * value n
def section10Input (N M Mstar d : Nat) : Nat :=
  2^N * 3^M * 5^Mstar * 17^(d-1) * 23

def reference (x : Nat) (k : Nat) : FractionPriority.Reference :=
  iter (FractionPriority.refStep table) k (.ready x)

def RefComputes (c n m : Nat) : Prop :=
  ∃ k, reference (catalogueInput c n) k = .halt (value m)

def CM2Computes (c n m : Nat) : Prop :=
  ∃ k,
    let t := CM2Lower.iter (CM2Lower.tgtStep (FractionLayout.machine table)) k
      (FractionLayout.start table (catalogueInput c n))
    CM2Lower.targetHalted (FractionLayout.machine table) t ∧ t.word = ⟨value m,0⟩

theorem compiledComputes (c n m : Nat) : CM2Computes c n m ↔ RefComputes c n m := by
  unfold CM2Computes RefComputes reference
  rw [FractionLayout.resultIff]
  constructor
  · rintro ⟨k,y,h,hy⟩
    have e := congrArg CM2Lower.Word.a hy
    change value m = y at e
    subst y
    exact ⟨k,h⟩
  · rintro ⟨k,h⟩
    exact ⟨k,value m,h,rfl⟩

/-- The source-side catalogue guarantee is a hypothesis, not a Lean axiom. -/
theorem conditionalCatalogue (G : Nat → Nat → Prop) (c : Nat)
    (sourceCorrect : ∀ n m, RefComputes c n m ↔ G n m) :
    ∀ n m, CM2Computes c n m ↔ G n m :=
  fun n m => (compiledComputes c n m).trans (sourceCorrect n m)

theorem catalogue77Zero : CM2Computes 77 0 0 :=
  (compiledComputes 77 0 0).2 ⟨16,rfl⟩

example : table.length = 24 := rfl
example : FractionPriority.choose 527 0 table = some (2,437) := rfl
example : FractionPriority.choose 31 0 table = some (14,37) := rfl
example : reference 527 1 = .ready 437 := rfl
example : reference 31 3 = .ready 299 := rfl
example : reference 589 5 = .ready 5083 := rfl
example : reference 11191 7 = .ready 86411 := rfl

/-- A genuine interpreted empty program, not a large universal lookup:
    d=1, N=1 and both bitsets 2 (single sentinel exponent 1). -/
example : section10Input 1 2 2 1 = 10350 := rfl

example : reference (section10Input 1 2 2 1) 17 = .halt 2 := rfl
example : reference (section10Input 2 2 2 1) 24 = .halt 4 := rfl

#print axioms compiledComputes
#print axioms conditionalCatalogue
#print axioms catalogue77Zero

end UMC.Polygame

namespace UMC.Polygame.Counter
open UMC
open UMC.Polygame (table reference)
open UMC.FractionProgram (iter iter_append)

/-- Only these control primes are excluded; data primes may be present. -/
def ControlClean (s : Nat) : Prop :=
  ∀ k ∈ ([23,29,31,37,41,43,47,53] : List Nat), k.Coprime s

theorem cleanMul {a b : Nat} (ha : ControlClean a) (hb : ControlClean b) :
    ControlClean (a*b) := fun k hk => (ha k hk).mul_right (hb k hk)

theorem cleanPow (a n : Nat) (ha : ControlClean a) : ControlClean (a^n) :=
  fun k hk => (ha k hk).symm.pow_left n |>.symm

theorem clean17 : ControlClean 17 := by
  intro k hk
  simp only [List.mem_cons, List.not_mem_nil, or_false] at hk
  rcases hk with rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl <;> decide

theorem clean19 : ControlClean 19 := by
  intro k hk
  simp only [List.mem_cons, List.not_mem_nil, or_false] at hk
  rcases hk with rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl <;> decide

private theorem reject (p q x d s : Nat) (hd : d ∣ q) (hn : d ≠ 1)
    (hc : d.Coprime (x*p)) (hs : d.Coprime s) :
    ¬ ((x*s)*p) % q = 0 := by
  intro ha
  have hq : q ∣ (x*s)*p := Nat.dvd_iff_mod_eq_zero.mpr ha
  have h : d ∣ (x*p)*s := by simpa [Nat.mul_right_comm] using Nat.dvd_trans hd hq
  have hd' := hc.dvd_of_dvd_mul_left h
  have hh : s.gcd d = 1 := hs.symm.gcd_eq_one
  have ht : d ∣ s.gcd d := Nat.dvd_gcd hd' (Nat.dvd_refl _)
  rw [hh, Nat.dvd_one] at ht
  exact hn ht


private theorem accept (p q x y s : Nat) (hq : 0 < q) (h : x*p=y*q) :
    ((x*s)*p) % q = 0 ∧ ((x*s)*p) / q = y*s := by
  rw [Nat.mul_right_comm x s p,h,Nat.mul_right_comm y q s]
  exact ⟨by simp, Nat.mul_div_cancel _ hq⟩

theorem noCarry (s : Nat) (h : ControlClean s)  :
    FractionPriority.choose (527*s) 0 table = some (2,437*s) := by
  have b0 := reject 583 559 527 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b1 := reject 629 551 527 29 s (by decide) (by decide) (by decide) (h 29 (by decide))
  obtain ⟨yes,out⟩ := accept 437 527 527 437 s (by decide) (by decide)
  simp only [table, FractionPriority.choose, FractionPriority.applies, UMC.Polygame.f, b0, b1, yes, if_false, if_pos, out, Nat.reduceAdd]

theorem toCarry (s : Nat) (h : ControlClean s) (h17 : Nat.Coprime 17 s) :
    FractionPriority.choose (31*s) 0 table = some (14,37*s) := by
  have b0 := reject 583 559 31 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b1 := reject 629 551 31 29 s (by decide) (by decide) (by decide) (h 29 (by decide))
  have b2 := reject 437 527 31 17 s (by decide) (by decide) (by decide) h17
  have b3 := reject 82 517 31 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b4 := reject 615 329 31 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b5 := reject 371 129 31 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b6 := reject 1 115 31 23 s (by decide) (by decide) (by decide) (h 23 (by decide))
  have b7 := reject 53 86 31 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b8 := reject 43 53 31 53 s (by decide) (by decide) (by decide) (h 53 (by decide))
  have b9 := reject 23 47 31 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b10 := reject 341 46 31 23 s (by decide) (by decide) (by decide) (h 23 (by decide))
  have b11 := reject 41 43 31 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b12 := reject 47 41 31 41 s (by decide) (by decide) (by decide) (h 41 (by decide))
  have b13 := reject 29 37 31 37 s (by decide) (by decide) (by decide) (h 37 (by decide))
  obtain ⟨yes,out⟩ := accept 37 31 31 37 s (by decide) (by decide)
  simp only [table, FractionPriority.choose, FractionPriority.applies, UMC.Polygame.f, b0, b1, b2, b3, b4, b5, b6, b7, b8, b9, b10, b11, b12, b13, yes, if_false, if_pos, out, Nat.reduceAdd]

theorem carryTo29 (s : Nat) (h : ControlClean s)  :
    FractionPriority.choose (37*s) 0 table = some (13,29*s) := by
  have b0 := reject 583 559 37 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b1 := reject 629 551 37 29 s (by decide) (by decide) (by decide) (h 29 (by decide))
  have b2 := reject 437 527 37 31 s (by decide) (by decide) (by decide) (h 31 (by decide))
  have b3 := reject 82 517 37 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b4 := reject 615 329 37 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b5 := reject 371 129 37 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b6 := reject 1 115 37 23 s (by decide) (by decide) (by decide) (h 23 (by decide))
  have b7 := reject 53 86 37 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b8 := reject 43 53 37 53 s (by decide) (by decide) (by decide) (h 53 (by decide))
  have b9 := reject 23 47 37 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b10 := reject 341 46 37 23 s (by decide) (by decide) (by decide) (h 23 (by decide))
  have b11 := reject 41 43 37 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b12 := reject 47 41 37 41 s (by decide) (by decide) (by decide) (h 41 (by decide))
  obtain ⟨yes,out⟩ := accept 29 37 37 29 s (by decide) (by decide)
  simp only [table, FractionPriority.choose, FractionPriority.applies, UMC.Polygame.f, b0, b1, b2, b3, b4, b5, b6, b7, b8, b9, b10, b11, b12, yes, if_false, if_pos, out, Nat.reduceAdd]

theorem carryLoop (s : Nat) (h : ControlClean s)  :
    FractionPriority.choose (551*s) 0 table = some (1,629*s) := by
  have b0 := reject 583 559 551 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  obtain ⟨yes,out⟩ := accept 629 551 551 629 s (by decide) (by decide)
  simp only [table, FractionPriority.choose, FractionPriority.applies, UMC.Polygame.f, b0, yes, if_false, if_pos, out, Nat.reduceAdd]

theorem carryExit (s : Nat) (h : ControlClean s) (h19 : Nat.Coprime 19 s) :
    FractionPriority.choose (29*s) 0 table = some (16,299*s) := by
  have b0 := reject 583 559 29 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b1 := reject 629 551 29 19 s (by decide) (by decide) (by decide) h19
  have b2 := reject 437 527 29 31 s (by decide) (by decide) (by decide) (h 31 (by decide))
  have b3 := reject 82 517 29 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b4 := reject 615 329 29 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b5 := reject 371 129 29 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b6 := reject 1 115 29 23 s (by decide) (by decide) (by decide) (h 23 (by decide))
  have b7 := reject 53 86 29 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b8 := reject 43 53 29 53 s (by decide) (by decide) (by decide) (h 53 (by decide))
  have b9 := reject 23 47 29 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b10 := reject 341 46 29 23 s (by decide) (by decide) (by decide) (h 23 (by decide))
  have b11 := reject 41 43 29 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b12 := reject 47 41 29 41 s (by decide) (by decide) (by decide) (h 41 (by decide))
  have b13 := reject 29 37 29 37 s (by decide) (by decide) (by decide) (h 37 (by decide))
  have b14 := reject 37 31 29 31 s (by decide) (by decide) (by decide) (h 31 (by decide))
  obtain ⟨yes,out⟩ := accept 299 29 29 299 s (by decide) (by decide)
  simp only [table, FractionPriority.choose, FractionPriority.applies, UMC.Polygame.f, b0, b1, b2, b3, b4, b5, b6, b7, b8, b9, b10, b11, b12, b13, b14, yes, if_false, if_pos, out, Nat.reduceAdd]


def payload (s a b : Nat) := s * 17^a * 19^b

theorem payloadClean (s a b : Nat) (h : ControlClean s) : ControlClean (payload s a b) :=
  cleanMul (cleanMul h (cleanPow 17 a clean17)) (cleanPow 19 b clean19)

private theorem refNext {x i y : Nat} (h : FractionPriority.choose x 0 table = some (i,y)) :
    FractionPriority.refStep table (.ready x) = .ready y := by
  simp [FractionPriority.refStep,h]

theorem clean13 : ControlClean 13 := by
  intro k hk
  simp only [List.mem_cons, List.not_mem_nil, or_false] at hk
  rcases hk with rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl <;> decide

theorem incrementNoCarry (s q a r : Nat) (hs : ControlClean s) :
    reference (31 * payload (s*13^q) (a+1) r) 1 =
      .ready (23 * payload (s*13^q) a (r+1)) := by
  have h := refNext (noCarry _ (payloadClean (s*13^q) a r (cleanMul hs (cleanPow 13 q clean13))))
  have hi : 31 * payload (s*13^q) (a+1) r = 527 * payload (s*13^q) a r := by
    rw [show 527 = 31*17 by decide]
    simp only [payload,Nat.pow_succ]
    ac_rfl
  have ho : 437 * payload (s*13^q) a r = 23 * payload (s*13^q) a (r+1) := by
    rw [show 437 = 23*19 by decide]
    simp only [payload,Nat.pow_succ]
    ac_rfl
  rw [hi,←ho]
  exact h

theorem transferPair (s a b : Nat) (hs : ControlClean s) :
    reference (29 * payload s a (b+1)) 2 = .ready (29 * payload s (a+1) b) := by
  have hp := payloadClean s a b hs
  have h := refNext (carryLoop _ hp)
  have h' := refNext (carryTo29 (payload s (a+1) b) (payloadClean _ _ _ hs))
  have hi : 29 * payload s a (b+1) = 551 * payload s a b := by
    rw [show 551 = 29*19 by decide]
    simp only [payload,Nat.pow_succ]
    ac_rfl
  have ho : 629 * payload s a b = 37 * payload s (a+1) b := by
    rw [show 629 = 37*17 by decide]
    simp only [payload,Nat.pow_succ]
    ac_rfl
  rw [hi]
  change iter (FractionPriority.refStep table) 2 (.ready (551*payload s a b)) = _
  rw [show (2:Nat)=1+1 by decide,iter_append]
  change FractionPriority.refStep table
    (FractionPriority.refStep table (.ready (551 * payload s a b))) = _
  rw [h,ho,h']

theorem transferAll (s a b : Nat) (hs : ControlClean s) :
    reference (29 * payload s a b) (2*b) = .ready (29 * payload s (a+b) 0) := by
  induction b generalizing a with
  | zero => rfl
  | succ b ih =>
    unfold reference at *
    have hp := transferPair s a b hs
    unfold reference at hp
    rw [show 2*(b+1)=2+2*b by omega,iter_append,hp,ih]
    rw [show a+1+b=a+(b+1) by omega]

theorem incrementCarry (s q r : Nat) (hs : ControlClean s)
    (h17 : Nat.Coprime 17 s) (h19 : Nat.Coprime 19 s) :
    reference (31 * payload (s*13^q) 0 r) (2*r+3) =
      .ready (23 * payload (s*13^(q+1)) r 0) := by
  let base := s*13^q
  have hb : ControlClean base := cleanMul hs (cleanPow 13 q clean13)
  have h17b : Nat.Coprime 17 base := h17.mul_right ((show Nat.Coprime 17 13 by decide).symm.pow_left q).symm
  have h19b : Nat.Coprime 19 base := h19.mul_right ((show Nat.Coprime 19 13 by decide).symm.pow_left q).symm
  have h17r : Nat.Coprime 17 (payload base 0 r) := by
    simpa [payload] using h17b.mul_right ((show Nat.Coprime 17 19 by decide).symm.pow_left r).symm
  have h19r : Nat.Coprime 19 (payload base r 0) := by
    simpa [payload] using h19b.mul_right ((show Nat.Coprime 19 17 by decide).symm.pow_left r).symm
  have ha := refNext (toCarry _ (payloadClean base 0 r hb) h17r)
  have hmove := refNext (carryTo29 _ (payloadClean base 0 r hb))
  have ht := transferAll base 0 r hb
  have he := refNext (carryExit _ (payloadClean base r 0 hb) h19r)
  change reference (31 * payload base 0 r) _ = _
  unfold reference at *
  rw [show 2*r+3 = 1+(1+(2*r+1)) by omega,iter_append]
  have ha' : iter (FractionPriority.refStep table) 1 (.ready (31 * payload base 0 r)) = _ := ha
  have hm' : iter (FractionPriority.refStep table) 1 (.ready (37 * payload base 0 r)) = _ := hmove
  have he' : iter (FractionPriority.refStep table) 1 (.ready (29 * payload base r 0)) = _ := he
  rw [ha',iter_append,hm',iter_append,ht,Nat.zero_add,he']
  rw [show 299 = 23*13 by decide]
  simp only [payload,base,Nat.pow_succ]
  ac_rfl


def node31 (s d q r : Nat) := 31 * payload (s*13^q) (d-1-r) r
def node23 (s d q r : Nat) := 23 * payload (s*13^q) (d-1-r) r

/-- Figure 4 / Table 2: increment q*d+r, keeping the normal form
    r19=r, r17=d-1-r. The side payload, including register eleven if
    desired, is left exactly as supplied. -/
theorem increment (s d q r : Nat) (hr : r < d) (hs : ControlClean s)
    (h17 : Nat.Coprime 17 s) (h19 : Nat.Coprime 19 s) :
    let carry := r+1=d
    let q' := if carry then q+1 else q
    let r' := if carry then 0 else r+1
    let ticks := if carry then 2*r+3 else 1
    r' < d ∧ q'*d+r' = q*d+r+1 ∧
    reference (node31 s d q r) ticks = .ready (node23 s d q' r') := by
  by_cases h : r+1=d
  · simp only [h, ↓reduceIte]
    refine ⟨by omega,?_,?_⟩
    · rw [Nat.add_mul, Nat.one_mul]; omega
    · simpa [node31,node23,show d-1-r = 0 by omega,show d-1-0 = r by omega] using incrementCarry s q r hs h17 h19
  · simp only [h, ↓reduceIte]
    refine ⟨by omega, by omega,?_⟩
    have he : d-1-(r+1)+1 = d-1-r := by omega
    simpa [node31,node23,he] using incrementNoCarry s q (d-1-(r+1)) r hs

#print axioms increment
#print axioms incrementNoCarry
#print axioms incrementCarry
end UMC.Polygame.Counter
