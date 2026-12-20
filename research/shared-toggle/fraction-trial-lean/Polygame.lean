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

namespace UMC.Polygame.Counter
open UMC
open UMC.Polygame (table reference)
open UMC.FractionProgram (iter iter_append)

theorem restore11 (s : Nat) (h : ControlClean s)  :
    FractionPriority.choose (517*s) 0 table = some (3,82*s) := by
  have b0 := reject 583 559 517 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b1 := reject 629 551 517 29 s (by decide) (by decide) (by decide) (h 29 (by decide))
  have b2 := reject 437 527 517 31 s (by decide) (by decide) (by decide) (h 31 (by decide))
  obtain ⟨yes,out⟩ := accept 82 517 517 82 s (by decide) (by decide)
  simp only [table, FractionPriority.choose, FractionPriority.applies, UMC.Polygame.f, b0, b1, b2, yes, if_false, if_pos, out, Nat.reduceAdd]

theorem restore7 (s : Nat) (h : ControlClean s) (h11 : Nat.Coprime 11 s) :
    FractionPriority.choose (329*s) 0 table = some (4,615*s) := by
  have b0 := reject 583 559 329 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b1 := reject 629 551 329 29 s (by decide) (by decide) (by decide) (h 29 (by decide))
  have b2 := reject 437 527 329 31 s (by decide) (by decide) (by decide) (h 31 (by decide))
  have b3 := reject 82 517 329 11 s (by decide) (by decide) (by decide) h11
  obtain ⟨yes,out⟩ := accept 615 329 329 615 s (by decide) (by decide)
  simp only [table, FractionPriority.choose, FractionPriority.applies, UMC.Polygame.f, b0, b1, b2, b3, yes, if_false, if_pos, out, Nat.reduceAdd]

theorem restoreReturn (s : Nat) (h : ControlClean s)  :
    FractionPriority.choose (41*s) 0 table = some (12,47*s) := by
  have b0 := reject 583 559 41 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b1 := reject 629 551 41 29 s (by decide) (by decide) (by decide) (h 29 (by decide))
  have b2 := reject 437 527 41 31 s (by decide) (by decide) (by decide) (h 31 (by decide))
  have b3 := reject 82 517 41 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b4 := reject 615 329 41 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b5 := reject 371 129 41 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b6 := reject 1 115 41 23 s (by decide) (by decide) (by decide) (h 23 (by decide))
  have b7 := reject 53 86 41 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b8 := reject 43 53 41 53 s (by decide) (by decide) (by decide) (h 53 (by decide))
  have b9 := reject 23 47 41 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b10 := reject 341 46 41 23 s (by decide) (by decide) (by decide) (h 23 (by decide))
  have b11 := reject 41 43 41 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  obtain ⟨yes,out⟩ := accept 47 41 41 47 s (by decide) (by decide)
  simp only [table, FractionPriority.choose, FractionPriority.applies, UMC.Polygame.f, b0, b1, b2, b3, b4, b5, b6, b7, b8, b9, b10, b11, yes, if_false, if_pos, out, Nat.reduceAdd]

theorem restoreFinish (s : Nat) (h : ControlClean s) (h7 : Nat.Coprime 7 s) (h11 : Nat.Coprime 11 s) :
    FractionPriority.choose (47*s) 0 table = some (9,23*s) := by
  have b0 := reject 583 559 47 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b1 := reject 629 551 47 29 s (by decide) (by decide) (by decide) (h 29 (by decide))
  have b2 := reject 437 527 47 31 s (by decide) (by decide) (by decide) (h 31 (by decide))
  have b3 := reject 82 517 47 11 s (by decide) (by decide) (by decide) h11
  have b4 := reject 615 329 47 7 s (by decide) (by decide) (by decide) h7
  have b5 := reject 371 129 47 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b6 := reject 1 115 47 23 s (by decide) (by decide) (by decide) (h 23 (by decide))
  have b7 := reject 53 86 47 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b8 := reject 43 53 47 53 s (by decide) (by decide) (by decide) (h 53 (by decide))
  obtain ⟨yes,out⟩ := accept 23 47 47 23 s (by decide) (by decide)
  simp only [table, FractionPriority.choose, FractionPriority.applies, UMC.Polygame.f, b0, b1, b2, b3, b4, b5, b6, b7, b8, yes, if_false, if_pos, out, Nat.reduceAdd]

theorem countEntry (s : Nat) (h : ControlClean s) (h5 : Nat.Coprime 5 s) :
    FractionPriority.choose (46*s) 0 table = some (10,341*s) := by
  have b0 := reject 583 559 46 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b1 := reject 629 551 46 29 s (by decide) (by decide) (by decide) (h 29 (by decide))
  have b2 := reject 437 527 46 31 s (by decide) (by decide) (by decide) (h 31 (by decide))
  have b3 := reject 82 517 46 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b4 := reject 615 329 46 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b5 := reject 371 129 46 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b6 := reject 1 115 46 5 s (by decide) (by decide) (by decide) h5
  have b7 := reject 53 86 46 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b8 := reject 43 53 46 53 s (by decide) (by decide) (by decide) (h 53 (by decide))
  have b9 := reject 23 47 46 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  obtain ⟨yes,out⟩ := accept 341 46 46 341 s (by decide) (by decide)
  simp only [table, FractionPriority.choose, FractionPriority.applies, UMC.Polygame.f, b0, b1, b2, b3, b4, b5, b6, b7, b8, b9, yes, if_false, if_pos, out, Nat.reduceAdd]


private theorem referenceAppend (x y z m n : Nat)
    (h : reference x m = .ready y) (hh : reference y n = .ready z) :
    reference x (m+n) = .ready z := by
  unfold reference at *
  rw [iter_append,h,hh]

private theorem cleanSmall (k : Nat) (hk : k ∈ ([2,3,5,7,11,13,15] : List Nat)) :
    ControlClean k := by
  intro p hp
  simp only [List.mem_cons,List.not_mem_nil,or_false] at hk hp
  rcases hk with rfl|rfl|rfl|rfl|rfl|rfl|rfl <;>
    rcases hp with rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl <;> decide

private theorem cleanData (s u v : Nat) (hs : ControlClean s) :
    ControlClean (s*7^u*11^v) :=
  cleanMul (cleanMul hs (cleanPow 7 u (cleanSmall 7 (by decide))))
    (cleanPow 11 v (cleanSmall 11 (by decide)))

private theorem restore11pair (s u v : Nat) (hs : ControlClean s) :
    reference (47*(s*7^u*11^(v+1))) 2 = .ready (47*((s*2)*7^u*11^v)) := by
  have hi : 47*(s*7^u*11^(v+1)) = 517*(s*7^u*11^v) := by
    rw [Nat.pow_succ,show 517=47*11 by decide]; ac_rfl
  have ho : 82*(s*7^u*11^v) = 41*((s*2)*7^u*11^v) := by
    rw [show 82=41*2 by decide]; ac_rfl
  rw [hi]
  apply referenceAppend _ (82*(s*7^u*11^v)) _ 1 1
  · exact refNext (restore11 _ (cleanData _ _ _ hs))
  · rw [ho]
    exact refNext (restoreReturn _ (cleanData _ _ _ (cleanMul hs (cleanSmall 2 (by decide)))))

private theorem restore7pair (s u : Nat) (hs : ControlClean s) (h11 : Nat.Coprime 11 s) :
    reference (47*(s*7^(u+1))) 2 = .ready (47*((s*15)*7^u)) := by
  have hi : 47*(s*7^(u+1)) = 329*(s*7^u) := by
    rw [Nat.pow_succ,show 329=47*7 by decide]; ac_rfl
  have ho : 615*(s*7^u) = 41*((s*15)*7^u) := by
    rw [show 615=41*15 by decide]; ac_rfl
  rw [hi]
  apply referenceAppend _ (615*(s*7^u)) _ 1 1
  · exact refNext (restore7 _ (cleanMul hs (cleanPow 7 u (cleanSmall 7 (by decide))))
      (h11.mul_right ((show Nat.Coprime 7 11 by decide).pow_left u).symm))
  · rw [ho]
    exact refNext (restoreReturn _
      (cleanMul (cleanMul hs (cleanSmall 15 (by decide))) (cleanPow 7 u (cleanSmall 7 (by decide)))))

/-- Node 47 first restores register 11 to register 2, before restoring
    register 7 into registers 3 and 5. -/
theorem restoreAll11 (s u v : Nat) (hs : ControlClean s) :
    reference (47*(s*7^u*11^v)) (2*v) = .ready (47*((s*2^v)*7^u)) := by
  induction v generalizing s with
  | zero => simp [reference,iter]
  | succ v ih =>
    rw [show 2*(v+1)=2+2*v by omega]
    apply referenceAppend _ _ _ 2 (2*v) (restore11pair s u v hs)
    have he : (s*2)*2^v = s*2^(v+1) := by rw [Nat.pow_succ]; ac_rfl
    rw [←he]
    exact ih _ (cleanMul hs (cleanSmall 2 (by decide)))

theorem restoreAll7 (s u : Nat) (hs : ControlClean s) (h11 : Nat.Coprime 11 s) :
    reference (47*(s*7^u)) (2*u) = .ready (47*(s*15^u)) := by
  induction u generalizing s with
  | zero => rfl
  | succ u ih =>
    rw [show 2*(u+1)=2+2*u by omega]
    apply referenceAppend _ _ _ 2 (2*u) (restore7pair s u hs h11)
    have he : (s*15)*15^u = s*15^(u+1) := by rw [Nat.pow_succ]; ac_rfl
    rw [←he]
    exact ih _ (cleanMul hs (cleanSmall 15 (by decide)))
      (h11.mul_right (by decide))

/-- Conway Fig. 4 (47 & 41): all transferred N is returned to prime 2;
    one unit of the remaining bitset is restored to each of 3 and 5 per
    unit of register 7. Unchanged payload s may already contain both
    2 and 3. No extra node markers or hidden quotient. -/
theorem restoreAt47 (s u v : Nat) (hs : ControlClean s)
    (h11 : Nat.Coprime 11 s) (h7 : Nat.Coprime 7 s) :
    reference (47*(s*7^u*11^v)) (2*v+2*u+1) =
      .ready (23*((s*2^v)*15^u)) := by
  rw [show 2*v+2*u+1=2*v+(2*u+1) by omega]
  apply referenceAppend _ _ _ (2*v) (2*u+1) (restoreAll11 s u v hs)
  have hs2 := cleanMul hs (cleanPow 2 v (cleanSmall 2 (by decide)))
  have h112 := h11.mul_right ((show Nat.Coprime 2 11 by decide).pow_left v).symm
  have h72 := h7.mul_right ((show Nat.Coprime 2 7 by decide).pow_left v).symm
  apply referenceAppend _ _ _ (2*u) 1 (restoreAll7 (s*2^v) u hs2 h112)
  exact refNext (restoreFinish _
    (cleanMul hs2 (cleanPow 15 u (cleanSmall 15 (by decide))))
    (h72.mul_right ((show Nat.Coprime 15 7 by decide).pow_left u).symm)
    (h112.mul_right ((show Nat.Coprime 15 11 by decide).pow_left u).symm))

/-- Exact node-23 count-entry transition when the 5 register is zero
    and there is a token in register 2. -/
theorem enterCount (s : Nat) (h : ControlClean s) (h5 : Nat.Coprime 5 s) :
    reference (23*(2*s)) 1 = .ready (31*(11*s)) := by
  have ha : 23*(2*s)=46*s := by rw [←Nat.mul_assoc]
  have hb : 31*(11*s)=341*s := by rw [←Nat.mul_assoc]
  rw [ha,hb]
  exact refNext (countEntry s h h5)

#print axioms restoreAt47
#print axioms enterCount

theorem countExit (s : Nat) (h : ControlClean s) (h5 : Nat.Coprime 5 s) (h2 : Nat.Coprime 2 s) :
    FractionPriority.choose (23*s) 0 table = some (17,47*s) := by
  have b0 := reject 583 559 23 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b1 := reject 629 551 23 29 s (by decide) (by decide) (by decide) (h 29 (by decide))
  have b2 := reject 437 527 23 31 s (by decide) (by decide) (by decide) (h 31 (by decide))
  have b3 := reject 82 517 23 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b4 := reject 615 329 23 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b5 := reject 371 129 23 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b6 := reject 1 115 23 5 s (by decide) (by decide) (by decide) h5
  have b7 := reject 53 86 23 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b8 := reject 43 53 23 53 s (by decide) (by decide) (by decide) (h 53 (by decide))
  have b9 := reject 23 47 23 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b10 := reject 341 46 23 2 s (by decide) (by decide) (by decide) h2
  have b11 := reject 41 43 23 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b12 := reject 47 41 23 41 s (by decide) (by decide) (by decide) (h 41 (by decide))
  have b13 := reject 29 37 23 37 s (by decide) (by decide) (by decide) (h 37 (by decide))
  have b14 := reject 37 31 23 31 s (by decide) (by decide) (by decide) (h 31 (by decide))
  have b16 := reject 299 29 23 29 s (by decide) (by decide) (by decide) (h 29 (by decide))
  obtain ⟨yes,out⟩ := accept 47 23 23 47 s (by decide) (by decide)
  simp only [table, FractionPriority.choose, FractionPriority.applies, UMC.Polygame.f, b0, b1, b2, b3, b4, b5, b6, b7, b8, b9, b10, b11, b12, b13, b14, b16, yes, if_false, if_pos, out, Nat.reduceAdd]


def countData (s k l : Nat) := s*2^k*11^l

private theorem countDataClean (s k l : Nat) (hs : ControlClean s) : ControlClean (countData s k l) :=
  cleanMul (cleanMul hs (cleanPow 2 k (cleanSmall 2 (by decide)))) (cleanPow 11 l (cleanSmall 11 (by decide)))

private theorem countDataCoprime (p s k l : Nat) (hs : p.Coprime s)
    (h2 : p.Coprime 2) (h11 : p.Coprime 11) : p.Coprime (countData s k l) :=
  (hs.mul_right (h2.symm.pow_left k).symm).mul_right (h11.symm.pow_left l).symm

private theorem counterCoprime5 (s q a r : Nat) (hs : Nat.Coprime 5 s) :
    Nat.Coprime 5 (payload (s*13^q) a r) :=
  ((hs.mul_right ((show Nat.Coprime 13 5 by decide).pow_left q).symm).mul_right
    ((show Nat.Coprime 17 5 by decide).pow_left a).symm).mul_right
    ((show Nat.Coprime 19 5 by decide).pow_left r).symm

theorem countOne (s d q r k l : Nat) (hr : r < d) (hs : ControlClean s)
    (h5 : Nat.Coprime 5 s) (h17 : Nat.Coprime 17 s) (h19 : Nat.Coprime 19 s) :
    ∃ t q' r', 0 < t ∧ r' < d ∧ q'*d+r' = q*d+r+1 ∧
      reference (node23 (countData s (k+1) l) d q r) t =
        .ready (node23 (countData s k (l+1)) d q' r') := by
  let w := payload (countData s k l * 13^q) (d-1-r) r
  have hi : node23 (countData s (k+1) l) d q r = 23*(2*w) := by
    simp only [w,node23,countData,payload,Nat.pow_succ]; ac_rfl
  have hm : node31 (countData s k (l+1)) d q r = 31*(11*w) := by
    simp only [w,node31,countData,payload,Nat.pow_succ]; ac_rfl
  have hw : ControlClean w := payloadClean _ _ _
    (cleanMul (countDataClean s k l hs) (cleanPow 13 q clean13))
  have hw5 : Nat.Coprime 5 w :=
    counterCoprime5 _ _ _ _ (countDataCoprime _ _ _ _ h5 (by decide) (by decide))
  have he := enterCount w hw hw5
  rw [←hi,←hm] at he
  have hInc := increment (countData s k (l+1)) d q r hr
    (countDataClean _ _ _ hs)
    (countDataCoprime _ _ _ _ h17 (by decide) (by decide))
    (countDataCoprime _ _ _ _ h19 (by decide) (by decide))
  dsimp only at hInc
  rcases hInc with ⟨hr',hv,ho⟩
  refine ⟨1+(if r+1=d then 2*r+3 else 1),_,_,by omega,hr',hv,?_⟩
  exact referenceAppend _ _ _ _ _ he ho

/-- At node 23 with no register 5, consume all N from register 2,
    transfer them to register 11 and add N to the encoded count. -/
theorem countAll (s d q r k l : Nat) (hr : r < d) (hs : ControlClean s)
    (h5 : Nat.Coprime 5 s) (h17 : Nat.Coprime 17 s) (h19 : Nat.Coprime 19 s) :
    ∃ t q' r', r' < d ∧ q'*d+r' = q*d+r+k ∧
      reference (node23 (countData s k l) d q r) t =
        .ready (node23 (countData s 0 (l+k)) d q' r') := by
  induction k generalizing q r l with
  | zero => exact ⟨0,q,r,hr,by omega,by rw [Nat.add_zero]; rfl⟩
  | succ k ih =>
    obtain ⟨t,q',r',_,hR,hVal,h1⟩ := countOne s d q r k l hr hs h5 h17 h19
    obtain ⟨u,q'',r'',hR',hVal',h2⟩ := ih q' r' (l+1) hR
    rw [show l+1+k = l+(k+1) by omega] at h2
    exact ⟨t+u,q'',r'',hR',by omega,referenceAppend _ _ _ _ _ h1 h2⟩

/-- Once registers 2 and 5 are empty, start the restoring loop. -/
theorem leaveCount (s : Nat) (hs : ControlClean s) (h5 : Nat.Coprime 5 s)
    (h2 : Nat.Coprime 2 s) : reference (23*s) 1 = .ready (47*s) :=
  refNext (countExit s hs h5 h2)

#print axioms countAll

private theorem payloadCoprime (p s q a r : Nat) (hs : p.Coprime s)
    (h13 : p.Coprime 13) (h17 : p.Coprime 17) (h19 : p.Coprime 19) :
    p.Coprime (payload (s*13^q) a r) :=
  ((hs.mul_right (h13.symm.pow_left q).symm).mul_right
    (h17.symm.pow_left a).symm).mul_right (h19.symm.pow_left r).symm

/-- Table 2, ordinary counting-and-restoration pass (rows 3→5):
    with the halved bitset buffered in 7, add N to the counter,
    restore the original N, and copy the buffered u into both 3 and 5.
    The caller must already have selected the nondispatch path; this
    theorem does not establish branching before that point. -/
theorem countRestore (s d q r N u : Nat) (hr : r < d) (hs : ControlClean s)
    (h2 : Nat.Coprime 2 s) (h5 : Nat.Coprime 5 s) (h7 : Nat.Coprime 7 s)
    (h11 : Nat.Coprime 11 s) (h17 : Nat.Coprime 17 s) (h19 : Nat.Coprime 19 s) :
    ∃ t q' r', 0 < t ∧ r' < d ∧ q'*d+r' = q*d+r+N ∧
      reference (node23 (s*2^N*7^u) d q r) t =
         .ready (node23 (s*2^N*15^u) d q' r') := by
  let B := s*7^u
  have hB := cleanMul hs (cleanPow 7 u (cleanSmall 7 (by decide)))
  have hB5 := h5.mul_right ((show Nat.Coprime 7 5 by decide).pow_left u).symm
  have hB17 := h17.mul_right ((show Nat.Coprime 7 17 by decide).pow_left u).symm
  have hB19 := h19.mul_right ((show Nat.Coprime 7 19 by decide).pow_left u).symm
  obtain ⟨k,q',r',hR,hVal,hk⟩ := countAll B d q r N 0 hr hB hB5 hB17 hB19
  have hi : countData B N 0 = s*2^N*7^u := by simp only [countData,B,Nat.pow_zero,Nat.mul_one]; ac_rfl
  let W := payload (s*13^q') (d-1-r') r'
  have hn : node23 (countData B 0 (0+N)) d q' r' = 23*(W*7^u*11^N) := by
    simp only [node23,countData,B,W,payload,Nat.pow_zero,Nat.mul_one,Nat.zero_add]; ac_rfl
  rw [hi,hn] at hk
  have hW : ControlClean W := payloadClean _ _ _ (cleanMul hs (cleanPow 13 q' clean13))
  have hW2 : Nat.Coprime 2 W := payloadCoprime _ _ _ _ _ h2 (by decide) (by decide) (by decide)
  have hW5 : Nat.Coprime 5 W := payloadCoprime _ _ _ _ _ h5 (by decide) (by decide) (by decide)
  have hW7 : Nat.Coprime 7 W := payloadCoprime _ _ _ _ _ h7 (by decide) (by decide) (by decide)
  have hW11 : Nat.Coprime 11 W := payloadCoprime _ _ _ _ _ h11 (by decide) (by decide) (by decide)
  have hleave := leaveCount (W*7^u*11^N) (cleanData _ _ _ hW)
    (hW5.mul_right ((show Nat.Coprime 7 5 by decide).pow_left u).symm |>.mul_right
      ((show Nat.Coprime 11 5 by decide).pow_left N).symm)
    (hW2.mul_right ((show Nat.Coprime 7 2 by decide).pow_left u).symm |>.mul_right
      ((show Nat.Coprime 11 2 by decide).pow_left N).symm)
  have hout := restoreAt47 W u N hW hW11 hW7
  have ho : 23*(W*2^N*15^u) = node23 (s*2^N*15^u) d q' r' := by
    simp only [node23,W,payload]; ac_rfl
  rw [ho] at hout
  exact ⟨k+(1+(2*N+2*u+1)),q',r',by omega,hR,hVal,
    referenceAppend _ _ _ _ _ hk (referenceAppend _ _ _ _ _ hleave hout)⟩

#print axioms countRestore

end UMC.Polygame.Counter

namespace UMC.Polygame.Counter
open UMC
open UMC.Polygame (table reference)
open UMC.FractionProgram (iter iter_append)

theorem halfDrop (s : Nat) (h : ControlClean s)  :
    FractionPriority.choose (115*s) 0 table = some (6,1*s) := by
  have b0 := reject 583 559 115 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b1 := reject 629 551 115 29 s (by decide) (by decide) (by decide) (h 29 (by decide))
  have b2 := reject 437 527 115 31 s (by decide) (by decide) (by decide) (h 31 (by decide))
  have b3 := reject 82 517 115 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b4 := reject 615 329 115 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b5 := reject 371 129 115 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  obtain ⟨yes,out⟩ := accept 1 115 115 1 s (by decide) (by decide)
  simp only [table, FractionPriority.choose, FractionPriority.applies, UMC.Polygame.f, b0, b1, b2, b3, b4, b5, yes, if_false, if_pos, out, Nat.reduceAdd]

theorem halfPair (s : Nat) (h : ControlClean s)  :
    FractionPriority.choose (15*s) 0 table = some (18,161*s) := by
  have b0 := reject 583 559 15 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b1 := reject 629 551 15 29 s (by decide) (by decide) (by decide) (h 29 (by decide))
  have b2 := reject 437 527 15 31 s (by decide) (by decide) (by decide) (h 31 (by decide))
  have b3 := reject 82 517 15 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b4 := reject 615 329 15 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b5 := reject 371 129 15 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b6 := reject 1 115 15 23 s (by decide) (by decide) (by decide) (h 23 (by decide))
  have b7 := reject 53 86 15 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b8 := reject 43 53 15 53 s (by decide) (by decide) (by decide) (h 53 (by decide))
  have b9 := reject 23 47 15 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b10 := reject 341 46 15 23 s (by decide) (by decide) (by decide) (h 23 (by decide))
  have b11 := reject 41 43 15 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b12 := reject 47 41 15 41 s (by decide) (by decide) (by decide) (h 41 (by decide))
  have b13 := reject 29 37 15 37 s (by decide) (by decide) (by decide) (h 37 (by decide))
  have b14 := reject 37 31 15 31 s (by decide) (by decide) (by decide) (h 31 (by decide))
  have b16 := reject 299 29 15 29 s (by decide) (by decide) (by decide) (h 29 (by decide))
  have b17 := reject 47 23 15 23 s (by decide) (by decide) (by decide) (h 23 (by decide))
  obtain ⟨yes,out⟩ := accept 161 15 15 161 s (by decide) (by decide)
  simp only [table, FractionPriority.choose, FractionPriority.applies, UMC.Polygame.f, b0, b1, b2, b3, b4, b5, b6, b7, b8, b9, b10, b11, b12, b13, b14, b16, b17, yes, if_false, if_pos, out, Nat.reduceAdd]

theorem oddNonzero (s : Nat) (h : ControlClean s) (h5 : Nat.Coprime 5 s) :
    FractionPriority.choose (19*s) 0 table = some (19,527*s) := by
  have b0 := reject 583 559 19 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b1 := reject 629 551 19 29 s (by decide) (by decide) (by decide) (h 29 (by decide))
  have b2 := reject 437 527 19 31 s (by decide) (by decide) (by decide) (h 31 (by decide))
  have b3 := reject 82 517 19 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b4 := reject 615 329 19 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b5 := reject 371 129 19 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b6 := reject 1 115 19 23 s (by decide) (by decide) (by decide) (h 23 (by decide))
  have b7 := reject 53 86 19 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b8 := reject 43 53 19 53 s (by decide) (by decide) (by decide) (h 53 (by decide))
  have b9 := reject 23 47 19 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b10 := reject 341 46 19 23 s (by decide) (by decide) (by decide) (h 23 (by decide))
  have b11 := reject 41 43 19 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b12 := reject 47 41 19 41 s (by decide) (by decide) (by decide) (h 41 (by decide))
  have b13 := reject 29 37 19 37 s (by decide) (by decide) (by decide) (h 37 (by decide))
  have b14 := reject 37 31 19 31 s (by decide) (by decide) (by decide) (h 31 (by decide))
  have b16 := reject 299 29 19 29 s (by decide) (by decide) (by decide) (h 29 (by decide))
  have b17 := reject 47 23 19 23 s (by decide) (by decide) (by decide) (h 23 (by decide))
  have b18 := reject 161 15 19 5 s (by decide) (by decide) (by decide) h5
  obtain ⟨yes,out⟩ := accept 527 19 19 527 s (by decide) (by decide)
  simp only [table, FractionPriority.choose, FractionPriority.applies, UMC.Polygame.f, b0, b1, b2, b3, b4, b5, b6, b7, b8, b9, b10, b11, b12, b13, b14, b16, b17, b18, yes, if_false, if_pos, out, Nat.reduceAdd]


def halfData (s a b u : Nat) := s * 3^a * 5^b * 7^u

theorem halfDataClean (s a b u : Nat) (hs : ControlClean s) :
    ControlClean (halfData s a b u) :=
  cleanMul (cleanMul (cleanMul hs (cleanPow 3 a (cleanSmall 3 (by decide))))
    (cleanPow 5 b (cleanSmall 5 (by decide)))) (cleanPow 7 u (cleanSmall 7 (by decide)))

theorem halfDropOne (s a b u : Nat) (hs : ControlClean s) :
    reference (23 * halfData s a (b+1) u) 1 = .ready (halfData s a b u) := by
  have hi : 23 * halfData s a (b+1) u = 115 * halfData s a b u := by
    rw [show 115 = 23*5 by decide]; simp only [halfData,Nat.pow_succ]; ac_rfl
  rw [hi]
  simpa using (refNext (halfDrop _ (halfDataClean s a b u hs)))

theorem halfPairStep (s a b u : Nat) (hs : ControlClean s) :
    reference (23 * halfData s (a+1) (b+2) u) 2 =
      .ready (23 * halfData s a b (u+1)) := by
  apply referenceAppend _ _ _ 1 1
    (halfDropOne s (a+1) (b+1) u hs)
  have hi : halfData s (a+1) (b+1) u = 15 * halfData s a b u := by
    rw [show 15=3*5 by decide]; simp only [halfData,Nat.pow_succ]; ac_rfl
  have ho : 23 * halfData s a b (u+1) = 161 * halfData s a b u := by
    rw [show 161=23*7 by decide]; simp only [halfData,Nat.pow_succ]; ac_rfl
  rw [hi,ho]
  exact refNext (halfPair _ (halfDataClean s a b u hs))

/-- Process exactly u pairs from the 5-register, decrementing 3 and
    incrementing 7 once per pair. An arbitrary suffix remains in 5. -/
theorem halfPairs (s a b u carry : Nat) (hs : ControlClean s) :
    reference (23 * halfData s (a+u) (b+2*u) carry) (2*u) =
      .ready (23 * halfData s a b (carry+u)) := by
  induction u generalizing carry with
  | zero => simp [reference,iter]
  | succ u ih =>
    rw [show a+(u+1)=a+u+1 by omega,show b+2*(u+1)=b+2*u+2 by omega,
      show 2*(u+1)=2+2*u by omega]
    apply referenceAppend _ _ _ 2 (2*u) (halfPairStep s (a+u) (b+2*u) carry hs)
    rw [show carry+(u+1)=carry+1+u by omega]
    exact ih (carry+1)

/-- Even bitset: 23→23, with the half placed in register 7 and 5 empty. -/
theorem halveEven (s M u : Nat) (hu : u ≤ M) (hs : ControlClean s) :
    reference (23 * halfData s M (2*u) 0) (2*u) =
      .ready (23 * halfData s (M-u) 0 u) := by
  simpa [show M-u+u=M by omega] using halfPairs s (M-u) 0 u 0 hs

/-- Odd bitset: reusable checkpoint at node 1, with the half in
    register 7 and 5 empty, before choosing by the residue in 19. -/
theorem halveOdd (s M u : Nat) (hu : u ≤ M) (hs : ControlClean s) :
    reference (23 * halfData s M (2*u+1) 0) (2*u+1) =
      .ready (halfData s (M-u) 0 u) := by
  have hp : reference (23 * halfData s M (2*u+1) 0) (2*u) =
      .ready (23 * halfData s (M-u) 1 u) := by
    simpa [show M-u+u=M by omega, Nat.add_comm] using halfPairs s (M-u) 1 u 0 hs
  exact referenceAppend _ _ _ (2*u) 1 hp (halfDropOne s (M-u) 0 u hs)

/-- At the odd checkpoint and a positive residue in 19, 527/19 first
    subtracts that register by 1 and enters 31 with one more unit in
    register 17. The noncarry 31→23 step restores q,r exactly. -/
theorem oddSkip (s q a r : Nat) (hs : ControlClean s) (h5 : Nat.Coprime 5 s) :
    reference (payload (s*13^q) a (r+1)) 2 =
      .ready (23 * payload (s*13^q) a (r+1)) := by
  have hi : payload (s*13^q) a (r+1) = 19 * payload (s*13^q) a r := by
    simp only [payload,Nat.pow_succ]; ac_rfl
  have hm : 527 * payload (s*13^q) a r = 31 * payload (s*13^q) (a+1) r := by
    rw [show 527=31*17 by decide]; simp only [payload,Nat.pow_succ]; ac_rfl
  rw [hi]
  apply referenceAppend _ _ _ 1 1 (refNext (oddNonzero _
    (payloadClean _ _ _ (cleanMul hs (cleanPow 13 q clean13)))
    (counterCoprime5 _ _ _ _ h5)))
  rw [hm, ←hi]
  exact incrementNoCarry s q a r hs

#print axioms halveEven
#print axioms halveOdd
#print axioms oddSkip

/-- Register 3 holds M, register 5 holds B, and the buffer 7 starts empty. -/
def scanState (s M B d q r : Nat) :=
  node23 (s*3^M*5^B) d q r

/-- After halving, register 5 is empty and register 7 holds floor(B/2). -/
def buffered (s M B d q r : Nat) :=
  payload (s*3^(M-B/2)*7^(B/2)*13^q) (d-1-r) r

/-- Table 2 rows 1→3: perform bitset halving and route the parity case.
    Odd with positive residue returns to node 23 and preserves the
    modular count. Odd with zero residue stops at the node-1 dispatch
    checkpoint, *not* a halting claim about the arithmetic program. -/
theorem halveAndSelect (s M B d q r : Nat) (hM : B/2 ≤ M) (_hr : r < d)
    (hs : ControlClean s) (hs5 : Nat.Coprime 5 s) :
    let odd := B%2=1
    let dispatch := odd ∧ r=0
    let ticks := if odd then 2*(B/2)+1+(if dispatch then 0 else 2) else 2*(B/2)
    reference (scanState s M B d q r) ticks =
      .ready ((if dispatch then 1 else 23) * buffered s M B d q r) := by
  dsimp only
  let C := payload (s*13^q) (d-1-r) r
  have hC := payloadClean (s*13^q) (d-1-r) r (cleanMul hs (cleanPow 13 q clean13))
  have hi : scanState s M B d q r = 23 * halfData C M B 0 := by
    simp only [scanState,node23,halfData,C,payload,Nat.pow_zero,Nat.mul_one]; ac_rfl
  have hb : halfData C (M-B/2) 0 (B/2) = buffered s M B d q r := by
    simp only [halfData,buffered,C,payload,Nat.pow_zero,Nat.mul_one]; ac_rfl
  rw [hi]
  by_cases ho : B%2=1
  · have hshape : B = 2*(B/2)+1 := by omega
    have hx : reference (23 * halfData C M B 0) (2*(B/2)+1) =
        .ready (buffered s M B d q r) := by
      rw [←hb]
      rw [show halfData C M B 0 = halfData C M (2*(B/2)+1) 0 by rw [←hshape]]
      exact halveOdd C M (B/2) hM hC
    by_cases h0 : r=0
    · simpa [ho,h0] using hx
    · simp only [ho,h0, and_false, ↓reduceIte]
      apply referenceAppend _ _ _ (2*(B/2)+1) 2 hx
      have hrshape : r-1+1 = r := by omega
      have hs' : ControlClean (s*3^(M-B/2)*7^(B/2)) :=
        cleanMul (cleanMul hs (cleanPow 3 _ (cleanSmall 3 (by decide))))
          (cleanPow 7 _ (cleanSmall 7 (by decide)))
      have hc5 : Nat.Coprime 5 (s*3^(M-B/2)*7^(B/2)) :=
        (hs5.mul_right ((show Nat.Coprime 3 5 by decide).pow_left _).symm).mul_right
          ((show Nat.Coprime 7 5 by decide).pow_left _).symm
      simpa only [buffered,hrshape] using
        oddSkip (s*3^(M-B/2)*7^(B/2)) q (d-1-r) (r-1) hs' hc5
  · have hshape : B = 2*(B/2) := by omega
    simp only [ho,false_and, ↓reduceIte]
    rw [←hb]
    rw [show halfData C M B 0 = halfData C M (2*(B/2)) 0 by rw [←hshape]]
    exact halveEven C M (B/2) hM hC

#print axioms halveAndSelect


/-- Complete nondispatch iteration: scan the low bit, add N to the
    count, restore N, and continue with the next bit. -/
theorem ordinaryScan (s M B d q r N : Nat) (hM : B/2 ≤ M) (hr : r < d)
    (hnd : ¬ (B%2=1 ∧ r=0)) (hs : ControlClean s)
    (h2 : Nat.Coprime 2 s) (h5 : Nat.Coprime 5 s) (h7 : Nat.Coprime 7 s)
    (h11 : Nat.Coprime 11 s) (h17 : Nat.Coprime 17 s) (h19 : Nat.Coprime 19 s) :
    ∃ t q' r', 0 < t ∧ r' < d ∧ q'*d+r'=q*d+r+N ∧
      reference (scanState (s*2^N) M B d q r) t =
      .ready (scanState (s*2^N) M (B/2) d q' r') := by
  let U := B/2
  let K := s*3^(M-U)
  have h3clean := cleanPow 3 (M-U) (cleanSmall 3 (by decide))
  have hK := cleanMul hs h3clean
  have hc (p : Nat) (hp : p.Coprime s) (h3 : Nat.Coprime 3 p) :
      p.Coprime K := hp.mul_right (h3.pow_left (M-U)).symm
  obtain ⟨t,q',r',ht,hr',hval,ho⟩ := countRestore K d q r N U hr hK
    (hc 2 h2 (by decide)) (hc 5 h5 (by decide)) (hc 7 h7 (by decide))
    (hc 11 h11 (by decide)) (hc 17 h17 (by decide)) (hc 19 h19 (by decide))
  have hsN := cleanMul hs (cleanPow 2 N (cleanSmall 2 (by decide)))
  have hsN5 := h5.mul_right ((show Nat.Coprime 2 5 by decide).pow_left N).symm
  have hb := halveAndSelect (s*2^N) M B d q r hM hr hsN hsN5
  dsimp only at hb
  simp only [hnd, ↓reduceIte] at hb
  have hb' : 23 * buffered (s*2^N) M B d q r = node23 (K*2^N*7^U) d q r := by
    simp only [buffered,node23,payload,K,U]; ac_rfl
  rw [hb'] at hb
  have ho' : node23 (K*2^N*15^U) d q' r' = scanState (s*2^N) M (B/2) d q' r' := by
    have hMU : M-U+U=M := by dsimp [U]; omega
    have hpow : 3^(M-U)*3^U = 3^M := by rw [←Nat.pow_add,hMU]
    unfold scanState
    change node23 ((s*3^(M-U))*2^N*15^U) d q' r' =
      node23 ((s*2^N)*3^M*5^U) d q' r'
    congr 1
    rw [show 15=3*5 by decide,Nat.mul_pow,←hpow]
    ac_rfl
  rw [ho'] at ho
  refine ⟨(if B%2=1 then 2*(B/2)+1+2 else 2*(B/2))+t,q',r',by omega,hr',hval,?_⟩
  exact referenceAppend _ _ _ _ _ hb ho

#print axioms ordinaryScan
end UMC.Polygame.Counter

namespace UMC.Polygame.Counter
open UMC
open UMC.Polygame (table reference)
open UMC.FractionProgram (iter iter_append)

theorem resetEntry (s : Nat) (h : ControlClean s) (h5 : Nat.Coprime 5 s) (h19 : Nat.Coprime 19 s) :
    FractionPriority.choose (7*s) 0 table = some (20,159*s) := by
  have b0 := reject 583 559 7 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b1 := reject 629 551 7 29 s (by decide) (by decide) (by decide) (h 29 (by decide))
  have b2 := reject 437 527 7 31 s (by decide) (by decide) (by decide) (h 31 (by decide))
  have b3 := reject 82 517 7 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b4 := reject 615 329 7 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b5 := reject 371 129 7 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b6 := reject 1 115 7 23 s (by decide) (by decide) (by decide) (h 23 (by decide))
  have b7 := reject 53 86 7 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b8 := reject 43 53 7 53 s (by decide) (by decide) (by decide) (h 53 (by decide))
  have b9 := reject 23 47 7 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b10 := reject 341 46 7 23 s (by decide) (by decide) (by decide) (h 23 (by decide))
  have b11 := reject 41 43 7 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b12 := reject 47 41 7 41 s (by decide) (by decide) (by decide) (h 41 (by decide))
  have b13 := reject 29 37 7 37 s (by decide) (by decide) (by decide) (h 37 (by decide))
  have b14 := reject 37 31 7 31 s (by decide) (by decide) (by decide) (h 31 (by decide))
  have b16 := reject 299 29 7 29 s (by decide) (by decide) (by decide) (h 29 (by decide))
  have b17 := reject 47 23 7 23 s (by decide) (by decide) (by decide) (h 23 (by decide))
  have b18 := reject 161 15 7 5 s (by decide) (by decide) (by decide) h5
  have b19 := reject 527 19 7 19 s (by decide) (by decide) (by decide) h19
  obtain ⟨yes,out⟩ := accept 159 7 7 159 s (by decide) (by decide)
  simp only [table, FractionPriority.choose, FractionPriority.applies, UMC.Polygame.f, b0, b1, b2, b3, b4, b5, b6, b7, b8, b9, b10, b11, b12, b13, b14, b16, b17, b18, b19, yes, if_false, if_pos, out, Nat.reduceAdd]

theorem resetReturn (s : Nat) (h : ControlClean s)  :
    FractionPriority.choose (53*s) 0 table = some (8,43*s) := by
  have b0 := reject 583 559 53 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b1 := reject 629 551 53 29 s (by decide) (by decide) (by decide) (h 29 (by decide))
  have b2 := reject 437 527 53 31 s (by decide) (by decide) (by decide) (h 31 (by decide))
  have b3 := reject 82 517 53 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b4 := reject 615 329 53 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b5 := reject 371 129 53 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b6 := reject 1 115 53 23 s (by decide) (by decide) (by decide) (h 23 (by decide))
  have b7 := reject 53 86 53 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  obtain ⟨yes,out⟩ := accept 43 53 53 43 s (by decide) (by decide)
  simp only [table, FractionPriority.choose, FractionPriority.applies, UMC.Polygame.f, b0, b1, b2, b3, b4, b5, b6, b7, yes, if_false, if_pos, out, Nat.reduceAdd]

theorem resetQuotient (s : Nat)   :
    FractionPriority.choose (559*s) 0 table = some (0,583*s) := by
  obtain ⟨yes,out⟩ := accept 583 559 559 583 s (by decide) (by decide)
  simp only [table, FractionPriority.choose, FractionPriority.applies, UMC.Polygame.f, yes, if_pos, out]

theorem resetRestore (s : Nat) (h : ControlClean s) (h13 : Nat.Coprime 13 s) :
    FractionPriority.choose (129*s) 0 table = some (5,371*s) := by
  have b0 := reject 583 559 129 13 s (by decide) (by decide) (by decide) h13
  have b1 := reject 629 551 129 29 s (by decide) (by decide) (by decide) (h 29 (by decide))
  have b2 := reject 437 527 129 31 s (by decide) (by decide) (by decide) (h 31 (by decide))
  have b3 := reject 82 517 129 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b4 := reject 615 329 129 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  obtain ⟨yes,out⟩ := accept 371 129 129 371 s (by decide) (by decide)
  simp only [table, FractionPriority.choose, FractionPriority.applies, UMC.Polygame.f, b0, b1, b2, b3, b4, yes, if_false, if_pos, out, Nat.reduceAdd]

theorem resetClear2 (s : Nat) (h : ControlClean s) (h13 : Nat.Coprime 13 s) (h3 : Nat.Coprime 3 s) :
    FractionPriority.choose (86*s) 0 table = some (7,53*s) := by
  have b0 := reject 583 559 86 13 s (by decide) (by decide) (by decide) h13
  have b1 := reject 629 551 86 29 s (by decide) (by decide) (by decide) (h 29 (by decide))
  have b2 := reject 437 527 86 31 s (by decide) (by decide) (by decide) (h 31 (by decide))
  have b3 := reject 82 517 86 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b4 := reject 615 329 86 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b5 := reject 371 129 86 3 s (by decide) (by decide) (by decide) h3
  have b6 := reject 1 115 86 23 s (by decide) (by decide) (by decide) (h 23 (by decide))
  obtain ⟨yes,out⟩ := accept 53 86 86 53 s (by decide) (by decide)
  simp only [table, FractionPriority.choose, FractionPriority.applies, UMC.Polygame.f, b0, b1, b2, b3, b4, b5, b6, yes, if_false, if_pos, out, Nat.reduceAdd]

theorem resetExit (s : Nat) (h : ControlClean s) (h13 : Nat.Coprime 13 s) (h3 : Nat.Coprime 3 s) (h2 : Nat.Coprime 2 s) :
    FractionPriority.choose (43*s) 0 table = some (11,41*s) := by
  have b0 := reject 583 559 43 13 s (by decide) (by decide) (by decide) h13
  have b1 := reject 629 551 43 29 s (by decide) (by decide) (by decide) (h 29 (by decide))
  have b2 := reject 437 527 43 31 s (by decide) (by decide) (by decide) (h 31 (by decide))
  have b3 := reject 82 517 43 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b4 := reject 615 329 43 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b5 := reject 371 129 43 3 s (by decide) (by decide) (by decide) h3
  have b6 := reject 1 115 43 23 s (by decide) (by decide) (by decide) (h 23 (by decide))
  have b7 := reject 53 86 43 2 s (by decide) (by decide) (by decide) h2
  have b8 := reject 43 53 43 53 s (by decide) (by decide) (by decide) (h 53 (by decide))
  have b9 := reject 23 47 43 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b10 := reject 341 46 43 23 s (by decide) (by decide) (by decide) (h 23 (by decide))
  obtain ⟨yes,out⟩ := accept 41 43 43 41 s (by decide) (by decide)
  simp only [table, FractionPriority.choose, FractionPriority.applies, UMC.Polygame.f, b0, b1, b2, b3, b4, b5, b6, b7, b8, b9, b10, yes, if_false, if_pos, out, Nat.reduceAdd]

theorem terminal17 (s : Nat) (h : ControlClean s) (h5 : Nat.Coprime 5 s) (h19 : Nat.Coprime 19 s) (h7 : Nat.Coprime 7 s) :
    FractionPriority.choose (17*s) 0 table = some (21,1*s) := by
  have b0 := reject 583 559 17 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b1 := reject 629 551 17 29 s (by decide) (by decide) (by decide) (h 29 (by decide))
  have b2 := reject 437 527 17 31 s (by decide) (by decide) (by decide) (h 31 (by decide))
  have b3 := reject 82 517 17 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b4 := reject 615 329 17 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b5 := reject 371 129 17 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b6 := reject 1 115 17 23 s (by decide) (by decide) (by decide) (h 23 (by decide))
  have b7 := reject 53 86 17 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b8 := reject 43 53 17 53 s (by decide) (by decide) (by decide) (h 53 (by decide))
  have b9 := reject 23 47 17 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b10 := reject 341 46 17 23 s (by decide) (by decide) (by decide) (h 23 (by decide))
  have b11 := reject 41 43 17 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b12 := reject 47 41 17 41 s (by decide) (by decide) (by decide) (h 41 (by decide))
  have b13 := reject 29 37 17 37 s (by decide) (by decide) (by decide) (h 37 (by decide))
  have b14 := reject 37 31 17 31 s (by decide) (by decide) (by decide) (h 31 (by decide))
  have b16 := reject 299 29 17 29 s (by decide) (by decide) (by decide) (h 29 (by decide))
  have b17 := reject 47 23 17 23 s (by decide) (by decide) (by decide) (h 23 (by decide))
  have b18 := reject 161 15 17 5 s (by decide) (by decide) (by decide) h5
  have b19 := reject 527 19 17 19 s (by decide) (by decide) (by decide) h19
  have b20 := reject 159 7 17 7 s (by decide) (by decide) (by decide) h7
  obtain ⟨yes,out⟩ := accept 1 17 17 1 s (by decide) (by decide)
  simp only [table, FractionPriority.choose, FractionPriority.applies, UMC.Polygame.f, b0, b1, b2, b3, b4, b5, b6, b7, b8, b9, b10, b11, b12, b13, b14, b16, b17, b18, b19, b20, yes, if_false, if_pos, out, Nat.reduceAdd]

theorem terminal13 (s : Nat) (h : ControlClean s) (h5 : Nat.Coprime 5 s) (h19 : Nat.Coprime 19 s) (h7 : Nat.Coprime 7 s) (h17 : Nat.Coprime 17 s) :
    FractionPriority.choose (13*s) 0 table = some (22,1*s) := by
  have b0 := reject 583 559 13 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b1 := reject 629 551 13 29 s (by decide) (by decide) (by decide) (h 29 (by decide))
  have b2 := reject 437 527 13 31 s (by decide) (by decide) (by decide) (h 31 (by decide))
  have b3 := reject 82 517 13 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b4 := reject 615 329 13 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b5 := reject 371 129 13 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b6 := reject 1 115 13 23 s (by decide) (by decide) (by decide) (h 23 (by decide))
  have b7 := reject 53 86 13 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b8 := reject 43 53 13 53 s (by decide) (by decide) (by decide) (h 53 (by decide))
  have b9 := reject 23 47 13 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b10 := reject 341 46 13 23 s (by decide) (by decide) (by decide) (h 23 (by decide))
  have b11 := reject 41 43 13 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b12 := reject 47 41 13 41 s (by decide) (by decide) (by decide) (h 41 (by decide))
  have b13 := reject 29 37 13 37 s (by decide) (by decide) (by decide) (h 37 (by decide))
  have b14 := reject 37 31 13 31 s (by decide) (by decide) (by decide) (h 31 (by decide))
  have b16 := reject 299 29 13 29 s (by decide) (by decide) (by decide) (h 29 (by decide))
  have b17 := reject 47 23 13 23 s (by decide) (by decide) (by decide) (h 23 (by decide))
  have b18 := reject 161 15 13 5 s (by decide) (by decide) (by decide) h5
  have b19 := reject 527 19 13 19 s (by decide) (by decide) (by decide) h19
  have b20 := reject 159 7 13 7 s (by decide) (by decide) (by decide) h7
  have b21 := reject 1 17 13 17 s (by decide) (by decide) (by decide) h17
  obtain ⟨yes,out⟩ := accept 1 13 13 1 s (by decide) (by decide)
  simp only [table, FractionPriority.choose, FractionPriority.applies, UMC.Polygame.f, b0, b1, b2, b3, b4, b5, b6, b7, b8, b9, b10, b11, b12, b13, b14, b16, b17, b18, b19, b20, b21, yes, if_false, if_pos, out, Nat.reduceAdd]

theorem terminal3 (s : Nat) (h : ControlClean s) (h5 : Nat.Coprime 5 s) (h19 : Nat.Coprime 19 s) (h7 : Nat.Coprime 7 s) (h17 : Nat.Coprime 17 s) (h13 : Nat.Coprime 13 s) :
    FractionPriority.choose (3*s) 0 table = some (23,1*s) := by
  have b0 := reject 583 559 3 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b1 := reject 629 551 3 29 s (by decide) (by decide) (by decide) (h 29 (by decide))
  have b2 := reject 437 527 3 31 s (by decide) (by decide) (by decide) (h 31 (by decide))
  have b3 := reject 82 517 3 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b4 := reject 615 329 3 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b5 := reject 371 129 3 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b6 := reject 1 115 3 23 s (by decide) (by decide) (by decide) (h 23 (by decide))
  have b7 := reject 53 86 3 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b8 := reject 43 53 3 53 s (by decide) (by decide) (by decide) (h 53 (by decide))
  have b9 := reject 23 47 3 47 s (by decide) (by decide) (by decide) (h 47 (by decide))
  have b10 := reject 341 46 3 23 s (by decide) (by decide) (by decide) (h 23 (by decide))
  have b11 := reject 41 43 3 43 s (by decide) (by decide) (by decide) (h 43 (by decide))
  have b12 := reject 47 41 3 41 s (by decide) (by decide) (by decide) (h 41 (by decide))
  have b13 := reject 29 37 3 37 s (by decide) (by decide) (by decide) (h 37 (by decide))
  have b14 := reject 37 31 3 31 s (by decide) (by decide) (by decide) (h 31 (by decide))
  have b16 := reject 299 29 3 29 s (by decide) (by decide) (by decide) (h 29 (by decide))
  have b17 := reject 47 23 3 23 s (by decide) (by decide) (by decide) (h 23 (by decide))
  have b18 := reject 161 15 3 5 s (by decide) (by decide) (by decide) h5
  have b19 := reject 527 19 3 19 s (by decide) (by decide) (by decide) h19
  have b20 := reject 159 7 3 7 s (by decide) (by decide) (by decide) h7
  have b21 := reject 1 17 3 17 s (by decide) (by decide) (by decide) h17
  have b22 := reject 1 13 3 13 s (by decide) (by decide) (by decide) h13
  obtain ⟨yes,out⟩ := accept 1 3 3 1 s (by decide) (by decide)
  simp only [table, FractionPriority.choose, FractionPriority.applies, UMC.Polygame.f, b0, b1, b2, b3, b4, b5, b6, b7, b8, b9, b10, b11, b12, b13, b14, b16, b17, b18, b19, b20, b21, b22, yes, if_false, if_pos, out, Nat.reduceAdd]


/-- Repeat exact single-node drops, preserving their chosen source program. -/
private theorem drain (p s n : Nat)
    (stepDrop : ∀ j, reference (s*p^(j+1)) 1 = .ready (s*p^j)) :
    reference (s*p^n) n = .ready s := by
  induction n with
  | zero => simp [reference, iter]
  | succ n ih =>
    rw [show n+1=1+n by omega]
    -- Only the elapsed-time occurrence is changed above; retain the exponent.
    have he : s*p^(1+n) = s*p^(n+1) := by rw [Nat.add_comm 1 n]
    rw [he]
    exact referenceAppend _ _ _ 1 n (stepDrop n) ih

structure PureSide (s : Nat) : Prop where
  control : ControlClean s
  two : Nat.Coprime 2 s
  three : Nat.Coprime 3 s
  five : Nat.Coprime 5 s
  seven : Nat.Coprime 7 s
  eleven : Nat.Coprime 11 s
  thirteen : Nat.Coprime 13 s
  seventeen : Nat.Coprime 17 s
  nineteen : Nat.Coprime 19 s

private theorem copow (p a n : Nat) (h : Nat.Coprime p a) : Nat.Coprime p (a^n) :=
  (h.symm.pow_left n).symm

private theorem purePow2Clean (s N : Nat) (hs : PureSide s) :
    ControlClean (s*2^N) :=
  cleanMul hs.control (cleanPow 2 N (cleanSmall 2 (by decide)))

private theorem terminalLeft (s N m q a : Nat) (hs : PureSide s) :
    reference (s*2^N*3^m*13^q*17^a) (a+q+m) = .ready (s*2^N) := by
  let K := s*2^N*3^m*13^q
  have hK := cleanMul (cleanMul (purePow2Clean s N hs) (cleanPow 3 m (cleanSmall 3 (by decide))))
    (cleanPow 13 q clean13)
  have coprimeK (p : Nat) (hp : p.Coprime s)
      (h2 : p.Coprime 2) (h3 : p.Coprime 3) (h13 : p.Coprime 13) : p.Coprime K :=
    ((hp.mul_right (copow _ _ _ h2)).mul_right (copow _ _ _ h3)).mul_right (copow _ _ _ h13)
  have hA : reference (K*17^a) a = .ready K := by
    apply drain
    intro j
    have hi : K*17^(j+1) = 17*(K*17^j) := by rw [Nat.pow_succ]; ac_rfl
    rw [hi]
    simpa only [Nat.one_mul] using (refNext (terminal17 _ (cleanMul hK (cleanPow 17 j clean17))
      ((coprimeK 5 hs.five (by decide) (by decide) (by decide)).mul_right (copow 5 17 j (by decide)))
      ((coprimeK 19 hs.nineteen (by decide) (by decide) (by decide)).mul_right (copow 19 17 j (by decide)))
      ((coprimeK 7 hs.seven (by decide) (by decide) (by decide)).mul_right (copow 7 17 j (by decide)))))
  let L := s*2^N*3^m
  have hL := cleanMul (purePow2Clean s N hs) (cleanPow 3 m (cleanSmall 3 (by decide)))
  have coprimeL (p : Nat) (hp : p.Coprime s)
      (h2 : p.Coprime 2) (h3 : p.Coprime 3) : p.Coprime L :=
    (hp.mul_right (copow _ _ _ h2)).mul_right (copow _ _ _ h3)
  have hQ : reference K q = .ready L := by
    change reference (L*13^q) q = .ready L
    apply drain
    intro j
    have hi : L*13^(j+1) = 13*(L*13^j) := by rw [Nat.pow_succ]; ac_rfl
    rw [hi]
    simpa only [Nat.one_mul] using (refNext (terminal13 _ (cleanMul hL (cleanPow 13 j clean13))
      ((coprimeL 5 hs.five (by decide) (by decide)).mul_right (copow 5 13 j (by decide)))
      ((coprimeL 19 hs.nineteen (by decide) (by decide)).mul_right (copow 19 13 j (by decide)))
      ((coprimeL 7 hs.seven (by decide) (by decide)).mul_right (copow 7 13 j (by decide)))
      ((coprimeL 17 hs.seventeen (by decide) (by decide)).mul_right (copow 17 13 j (by decide)))))
  have hM : reference L m = .ready (s*2^N) := by
    change reference ((s*2^N)*3^m) m = .ready (s*2^N)
    apply drain
    intro j
    have hi : s*2^N*3^(j+1) = 3*(s*2^N*3^j) := by rw [Nat.pow_succ]; ac_rfl
    rw [hi]
    simpa only [Nat.one_mul] using (refNext (terminal3 _ (cleanMul (purePow2Clean s N hs) (cleanPow 3 j (cleanSmall 3 (by decide))))
      ((hs.five.mul_right (copow 5 2 N (by decide))).mul_right (copow 5 3 j (by decide)))
      ((hs.nineteen.mul_right (copow 19 2 N (by decide))).mul_right (copow 19 3 j (by decide)))
      ((hs.seven.mul_right (copow 7 2 N (by decide))).mul_right (copow 7 3 j (by decide)))
      ((hs.seventeen.mul_right (copow 17 2 N (by decide))).mul_right (copow 17 3 j (by decide)))
      ((hs.thirteen.mul_right (copow 13 2 N (by decide))).mul_right (copow 13 3 j (by decide)))))
  exact referenceAppend _ _ _ _ _ (referenceAppend _ _ _ _ _ hA hQ) hM

#print axioms terminalLeft

theorem terminalNoRule (s N : Nat) (h : PureSide s) :
    FractionPriority.choose (s*2^N) 0 table = none := by
  have clean := purePow2Clean s N h
  have b0 := reject 583 559 1 43 (s*2^N) (by decide) (by decide) (by decide) (clean 43 (by decide))
  have b1 := reject 629 551 1 29 (s*2^N) (by decide) (by decide) (by decide) (clean 29 (by decide))
  have b2 := reject 437 527 1 31 (s*2^N) (by decide) (by decide) (by decide) (clean 31 (by decide))
  have b3 := reject 82 517 1 47 (s*2^N) (by decide) (by decide) (by decide) (clean 47 (by decide))
  have b4 := reject 615 329 1 47 (s*2^N) (by decide) (by decide) (by decide) (clean 47 (by decide))
  have b5 := reject 371 129 1 43 (s*2^N) (by decide) (by decide) (by decide) (clean 43 (by decide))
  have b6 := reject 1 115 1 23 (s*2^N) (by decide) (by decide) (by decide) (clean 23 (by decide))
  have b7 := reject 53 86 1 43 (s*2^N) (by decide) (by decide) (by decide) (clean 43 (by decide))
  have b8 := reject 43 53 1 53 (s*2^N) (by decide) (by decide) (by decide) (clean 53 (by decide))
  have b9 := reject 23 47 1 47 (s*2^N) (by decide) (by decide) (by decide) (clean 47 (by decide))
  have b10 := reject 341 46 1 23 (s*2^N) (by decide) (by decide) (by decide) (clean 23 (by decide))
  have b11 := reject 41 43 1 43 (s*2^N) (by decide) (by decide) (by decide) (clean 43 (by decide))
  have b12 := reject 47 41 1 41 (s*2^N) (by decide) (by decide) (by decide) (clean 41 (by decide))
  have b13 := reject 29 37 1 37 (s*2^N) (by decide) (by decide) (by decide) (clean 37 (by decide))
  have b14 := reject 37 31 1 31 (s*2^N) (by decide) (by decide) (by decide) (clean 31 (by decide))
  have b16 := reject 299 29 1 29 (s*2^N) (by decide) (by decide) (by decide) (clean 29 (by decide))
  have b17 := reject 47 23 1 23 (s*2^N) (by decide) (by decide) (by decide) (clean 23 (by decide))
  have b18 := reject 161 15 1 3 (s*2^N) (by decide) (by decide) (by decide) (h.three.mul_right (copow 3 2 N (by decide)))
  have b19 := reject 527 19 1 19 (s*2^N) (by decide) (by decide) (by decide) (h.nineteen.mul_right (copow 19 2 N (by decide)))
  have b20 := reject 159 7 1 7 (s*2^N) (by decide) (by decide) (by decide) (h.seven.mul_right (copow 7 2 N (by decide)))
  have b21 := reject 1 17 1 17 (s*2^N) (by decide) (by decide) (by decide) (h.seventeen.mul_right (copow 17 2 N (by decide)))
  have b22 := reject 1 13 1 13 (s*2^N) (by decide) (by decide) (by decide) (h.thirteen.mul_right (copow 13 2 N (by decide)))
  have b23 := reject 1 3 1 3 (s*2^N) (by decide) (by decide) (by decide) (h.three.mul_right (copow 3 2 N (by decide)))
  simp only [Nat.one_mul] at b0 b1 b2 b3 b4 b5 b6 b7 b8 b9 b10 b11 b12 b13 b14 b16 b17 b18 b19 b20 b21 b22 b23
  simp only [table, FractionPriority.choose,FractionPriority.applies,UMC.Polygame.f,
    b0, b1, b2, b3, b4, b5, b6, b7, b8, b9, b10, b11, b12, b13, b14, b16, b17, b18, b19, b20, b21, b22, b23,if_false]

theorem sentinelCleanup (s N M q d : Nat) (hd : 0 < d) (hs : PureSide s) :
    reference (scanState (s*2^N) M 1 d q 0) (1+(d-1+q+M)+1) =
      .halt (s*2^N) := by
  have hn := halveAndSelect (s*2^N) M 1 d q 0 (by simp) hd
    (purePow2Clean s N hs) (hs.five.mul_right (copow 5 2 N (by decide)))
  have hn' : reference (scanState (s*2^N) M 1 d q 0) 1 =
      .ready (s*2^N*3^M*13^q*17^(d-1)) := by
    simpa [buffered,payload] using hn
  have hh : FractionPriority.refStep table (.ready (s*2^N)) = .halt (s*2^N) := by
    simp [FractionPriority.refStep,terminalNoRule s N hs]
  have hclean := terminalLeft s N M q (d-1) hs
  unfold reference at *
  rw [iter_append,iter_append,hn',hclean]
  exact hh

#print axioms sentinelCleanup

private theorem movePowers (p z s a b : Nat)
    (move : ∀ i j, reference (43*(s*z^i*p^(j+1))) 2 =
      .ready (43*(s*z^(i+1)*p^j))) :
    reference (43*(s*z^a*p^b)) (2*b) = .ready (43*(s*z^(a+b))) := by
  induction b generalizing a with
  | zero => simp [reference,iter]
  | succ b ih =>
    rw [show 2*(b+1)=2+2*b by omega]
    rw [show a+(b+1)=a+1+b by omega]
    exact referenceAppend _ _ _ _ _ (move a b) (ih (a+1))

theorem resetMove13 (s a b : Nat) (hs : ControlClean s) :
    reference (43*(s*11^a*13^b)) (2*b) = .ready (43*(s*11^(a+b))) := by
  apply movePowers
  intro i j
  have h : ControlClean (s*11^i*13^j) :=
    cleanMul (cleanMul hs (cleanPow 11 i (cleanSmall 11 (by decide)))) (cleanPow 13 j clean13)
  have hi : 43*(s*11^i*13^(j+1)) = 559*(s*11^i*13^j) := by
    rw [show 559=43*13 by decide,Nat.pow_succ]; ac_rfl
  have ho : 583*(s*11^i*13^j) = 53*(s*11^(i+1)*13^j) := by
    rw [show 583=53*11 by decide,Nat.pow_succ]; ac_rfl
  rw [hi]
  apply referenceAppend _ _ _ 1 1 (refNext (resetQuotient _))
  rw [ho]
  exact refNext (resetReturn _ (cleanMul (cleanMul hs
    (cleanPow 11 (i+1) (cleanSmall 11 (by decide)))) (cleanPow 13 j clean13)))

theorem resetMove3 (s a b : Nat) (hs : ControlClean s) (h13 : Nat.Coprime 13 s) :
    reference (43*(s*7^a*3^b)) (2*b) = .ready (43*(s*7^(a+b))) := by
  apply movePowers
  intro i j
  have h (i : Nat) : ControlClean (s*7^i*3^j) :=
    cleanMul (cleanMul hs (cleanPow 7 i (cleanSmall 7 (by decide))))
      (cleanPow 3 j (cleanSmall 3 (by decide)))
  have hi : 43*(s*7^i*3^(j+1)) = 129*(s*7^i*3^j) := by
    rw [show 129=43*3 by decide,Nat.pow_succ]; ac_rfl
  have ho : 371*(s*7^i*3^j) = 53*(s*7^(i+1)*3^j) := by
    rw [show 371=53*7 by decide,Nat.pow_succ]; ac_rfl
  rw [hi]
  apply referenceAppend _ _ _ 1 1 (refNext (resetRestore _ (h i)
    ((h13.mul_right (copow 13 7 i (by decide))).mul_right (copow 13 3 j (by decide)))))
  rw [ho]
  exact refNext (resetReturn _ (h (i+1)))

theorem resetDrain2 (s n : Nat) (hs : ControlClean s)
    (h13 : Nat.Coprime 13 s) (h3 : Nat.Coprime 3 s) :
    reference (43*(s*2^n)) (2*n) = .ready (43*s) := by
  have hm : ∀ i j, reference (43*(s*1^i*2^(j+1))) 2 =
      .ready (43*(s*1^(i+1)*2^j)) := by
    intro i j
    simp only [Nat.one_pow,Nat.mul_one]
    have h := cleanMul hs (cleanPow 2 j (cleanSmall 2 (by decide)))
    have hi : 43*(s*2^(j+1)) = 86*(s*2^j) := by
      rw [show 86=43*2 by decide,Nat.pow_succ]; ac_rfl
    rw [hi]
    exact referenceAppend _ _ _ 1 1 (refNext (resetClear2 _ h
      (h13.mul_right (copow 13 2 j (by decide))) (h3.mul_right (copow 3 2 j (by decide)))))
      (refNext (resetReturn _ h))
  simpa using movePowers 2 1 s 0 n hm

#print axioms resetMove13
#print axioms resetMove3
#print axioms resetDrain2

/-- Reset (as opposed to sentinel cleanup) starts with positive 7
    buffer and no 5 or 19. M=m+1+u is the preserved catalogue bitset.
    q becomes the new N, while the modulus register is restored. -/
theorem resetCore (s N m u q a : Nat) (hs : PureSide s) :
    ∃ t, 0 < t ∧
      reference (s*17^a*2^N*3^m*7^(u+1)*13^q) t =
        .ready (23*(s*17^a*2^q*15^(m+1+u))) := by
  let B := s*17^a
  have hB := cleanMul hs.control (cleanPow 17 a clean17)
  have hBp (p : Nat) (hp : p.Coprime s) (hp17 : p.Coprime 17) : p.Coprime B :=
    hp.mul_right (copow _ _ _ hp17)
  let S := B*2^N*3^m*7^u*13^q
  have hS : ControlClean S :=
    cleanMul (cleanMul (cleanMul (cleanMul hB (cleanPow 2 N (cleanSmall 2 (by decide))))
      (cleanPow 3 m (cleanSmall 3 (by decide)))) (cleanPow 7 u (cleanSmall 7 (by decide))))
      (cleanPow 13 q clean13)
  have hSp (p : Nat) (h : p.Coprime B) (h2 : p.Coprime 2) (h3 : p.Coprime 3)
      (h7 : p.Coprime 7) (h13 : p.Coprime 13) : p.Coprime S :=
    (((h.mul_right (copow _ _ _ h2)).mul_right (copow _ _ _ h3)).mul_right (copow _ _ _ h7)).mul_right
      (copow _ _ _ h13)
  have he := refNext (resetEntry S hS
    (hSp 5 (hBp 5 hs.five (by decide)) (by decide) (by decide) (by decide) (by decide))
    (hSp 19 (hBp 19 hs.nineteen (by decide)) (by decide) (by decide) (by decide) (by decide)))
  have hi : 7*S = s*17^a*2^N*3^m*7^(u+1)*13^q := by
    simp only [S,B,Nat.pow_succ]; ac_rfl
  rw [hi] at he
  have ht := refNext (resetReturn (3*S) (cleanMul (cleanSmall 3 (by decide)) hS))
  have ht' : reference (159*S) 1 = .ready (43*(B*2^N*3^(m+1)*7^u*13^q)) := by
    have hm : 159*S = 53*(3*S) := by
      rw [show 159=53*3 by decide,Nat.mul_assoc]
    have hn : 43*(3*S) = 43*(B*2^N*3^(m+1)*7^u*13^q) := by
      simp only [S,Nat.pow_succ]; ac_rfl
    rw [hm,←hn]
    exact ht
  let S13 := B*2^N*3^(m+1)*7^u
  have hS13 : ControlClean S13 :=
    cleanMul (cleanMul (cleanMul hB (cleanPow 2 N (cleanSmall 2 (by decide))))
      (cleanPow 3 (m+1) (cleanSmall 3 (by decide)))) (cleanPow 7 u (cleanSmall 7 (by decide)))
  have hq := resetMove13 S13 0 q hS13
  simp only [Nat.pow_zero,Nat.mul_one,Nat.zero_add] at hq
  let S3 := B*2^N*11^q
  have hS3 : ControlClean S3 :=
    cleanMul (cleanMul hB (cleanPow 2 N (cleanSmall 2 (by decide))))
      (cleanPow 11 q (cleanSmall 11 (by decide)))
  have hS3p (p : Nat) (h : p.Coprime B) (h2 : p.Coprime 2) (h11 : p.Coprime 11) :
      p.Coprime S3 :=
    (h.mul_right (copow _ _ _ h2)).mul_right (copow _ _ _ h11)
  have hm := resetMove3 S3 u (m+1) hS3
    (hS3p 13 (hBp 13 hs.thirteen (by decide)) (by decide) (by decide))
  have hs3 : 43*(S3*7^u*3^(m+1)) = 43*(S13*11^q) := by
    simp only [S3,S13]; ac_rfl
  rw [hs3] at hm
  let W := B*11^q*7^(m+1+u)
  have hW : ControlClean W := cleanMul (cleanMul hB (cleanPow 11 q (cleanSmall 11 (by decide))))
    (cleanPow 7 (m+1+u) (cleanSmall 7 (by decide)))
  have hWp (p : Nat) (h : p.Coprime B) (h11 : p.Coprime 11) (h7 : p.Coprime 7) :
      p.Coprime W := (h.mul_right (copow _ _ _ h11)).mul_right (copow _ _ _ h7)
  have hW13 := hWp 13 (hBp 13 hs.thirteen (by decide)) (by decide) (by decide)
  have hW3 := hWp 3 (hBp 3 hs.three (by decide)) (by decide) (by decide)
  have hd := resetDrain2 W N hW hW13 hW3
  have heq : 43*(W*2^N) = 43*(S3*7^(u+(m+1))) := by
    rw [show u+(m+1)=m+1+u by omega]
    simp only [W,S3]; ac_rfl
  rw [heq] at hd
  have hx := refNext (resetExit W hW hW13 hW3
    (hWp 2 (hBp 2 hs.two (by decide)) (by decide) (by decide)))
  have hy := refNext (restoreReturn W hW)
  have hz := restoreAt47 B (m+1+u) q hB (hBp 11 hs.eleven (by decide)) (hBp 7 hs.seven (by decide))
  have hz' : 47*W = 47*(B*7^(m+1+u)*11^q) := by simp only [W]; ac_rfl
  rw [←hz'] at hz
  refine ⟨1+(1+(2*q+(2*(m+1)+(2*N+(1+(1+(2*q+2*(m+1+u)+1))))))), by omega, ?_⟩
  exact referenceAppend _ _ _ _ _ he (referenceAppend _ _ _ _ _ ht'
    (referenceAppend _ _ _ _ _ hq (referenceAppend _ _ _ _ _ hm
    (referenceAppend _ _ _ _ _ hd (referenceAppend _ _ _ _ _ hx
    (referenceAppend _ _ _ _ _ hy hz))))))

#print axioms resetCore

/-- A non-sentinel selected bit resets to a clean scan, continuing
    with catalogue bitset M and new N=q. -/
theorem selectedReset (s N M B d q : Nat) (hM : B/2 ≤ M) (hd : 0 < d)
    (hodd : B%2=1) (hB : 1 < B) (hs : PureSide s) :
    ∃ t, 0 < t ∧ reference (scanState (s*2^N) M B d q 0) t =
      .ready (scanState (s*2^q) M M d 0 0) := by
  let u := B/2-1
  let m := M-B/2
  have hu : u+1=B/2 := by dsimp [u]; omega
  have hmu : m+1+u=M := by dsimp [m]; omega
  have ha := halveAndSelect (s*2^N) M B d q 0 hM hd
    (purePow2Clean s N hs) (hs.five.mul_right (copow 5 2 N (by decide)))
  dsimp only at ha
  simp only [hodd,true_and, ↓reduceIte,Nat.add_zero,Nat.one_mul] at ha
  obtain ⟨k,hk,he⟩ := resetCore s N m u q (d-1) hs
  have hi : s*17^(d-1)*2^N*3^m*7^(u+1)*13^q = buffered (s*2^N) M B d q 0 := by
    rw [hu]
    simp only [buffered,payload,m,Nat.sub_zero,Nat.pow_zero,Nat.mul_one]; ac_rfl
  rw [hi,hmu] at he
  have ho : 23*(s*17^(d-1)*2^q*15^M) = scanState (s*2^q) M M d 0 0 := by
    simp only [scanState,node23,payload,Nat.sub_zero,Nat.pow_zero,Nat.mul_one,
      show 15=3*5 by decide,Nat.mul_pow]; ac_rfl
  rw [ho] at he
  exact ⟨2*(B/2)+1+k,by omega,referenceAppend _ _ _ _ _ ha he⟩

theorem sentinelVsReset (s N M B d q : Nat) (hM : B/2 ≤ M) (hd : 0 < d)
    (hodd : B%2=1) (hs : PureSide s) :
    if B=1 then
      ∃ t, 0 < t ∧ reference (scanState (s*2^N) M B d q 0) t = .halt (s*2^N)
    else
      ∃ t, 0 < t ∧ reference (scanState (s*2^N) M B d q 0) t =
        .ready (scanState (s*2^q) M M d 0 0) := by
  by_cases h : B=1
  · subst B
    exact ⟨_,by omega,sentinelCleanup s N M q d hd hs⟩
  · simp only [if_neg h]
    exact selectedReset s N M B d q hM hd hodd (by omega) hs

/-- If a scan reaches a ready checkpoint, it cannot have been halted
    earlier, since reference halt is absorbing. -/
theorem noHaltBeforeReady (x y n k v : Nat) (hk : k ≤ n)
    (he : reference x n = .ready y) : reference x k ≠ .halt v := by
  intro hh
  unfold reference at he hh
  rw [show n=k+(n-k) by omega,iter_append,hh] at he
  have fixed : FractionPriority.refStep table (.halt v) = .halt v := rfl
  rw [FractionProgram.stays _ _ fixed] at he
  cases he


theorem pureOne : PureSide 1 := by
  constructor
  · intro p _
    simp
  all_goals decide

theorem sentinelFirstHalt (s N M q d : Nat) (hd : 0 < d) (hs : PureSide s) :
    (∀ k < 1+(d-1+q+M)+1, ∀ v, reference (scanState (s*2^N) M 1 d q 0) k ≠ .halt v) ∧
    reference (scanState (s*2^N) M 1 d q 0) (1+(d-1+q+M)+1) = .halt (s*2^N) := by
  have hn := halveAndSelect (s*2^N) M 1 d q 0 (by simp) hd
    (purePow2Clean s N hs) (hs.five.mul_right (copow 5 2 N (by decide)))
  have hn' : reference (scanState (s*2^N) M 1 d q 0) 1 =
      .ready (s*2^N*3^M*13^q*17^(d-1)) := by
    simpa [buffered,payload] using hn
  have hReady := referenceAppend _ _ _ _ _ hn' (terminalLeft s N M q (d-1) hs)
  exact ⟨fun k hk v => noHaltBeforeReady _ _ _ k v (by omega) hReady,
    sentinelCleanup s N M q d hd hs⟩

#print axioms sentinelFirstHalt
#print axioms selectedReset
#print axioms sentinelVsReset
#print axioms noHaltBeforeReady
end UMC.Polygame.Counter
