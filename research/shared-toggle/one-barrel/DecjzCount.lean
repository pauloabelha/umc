import DecjzFeedback

/-! Exact cost of the existing direct DECJZ network, derived from its
physical-primitive trace (not a source-level instruction counter).
Its closed countdown visits 2v - popcount(v) + 2w ideal rooms. -/
open FixedNeighbor FixedNeighbor.SignedReplay
namespace MarbleRelay.OneBarrel.Decjz

def ones : List Bool → Nat
  | [] => 0
  | b :: bs => b.toNat + ones bs

theorem ones_zero (xs : List Bool) (h : value xs = 0) : ones xs = 0 := by
  induction xs with
  | nil => rfl
  | cons b bs ih =>
    cases b <;> simp [value] at h
    have z : value bs = 0 := by omega
    simp [ones, ih z]

/-- Each successful borrow flips leading zero bits to one and the first
one to zero. The old and new population counts account for every visit. -/
theorem scan_count (width : Nat) (xs : List Bool) (s : Memory) :
    ∃ k ys, k ≤ xs.length ∧ ys.length = xs.length ∧
      Steps (wires width) k (entry xs.length) (load xs s)
        (if value xs = 0 then .inlet 0 1 else .terminal .next) (load ys s) ∧
      (if value xs = 0 then k = xs.length ∧ ys = List.replicate xs.length true
        else 0 < k ∧ value ys + 1 = value xs ∧ k + ones xs = ones ys + 2) := by
  induction xs generalizing s with
  | nil =>
    exact ⟨0,[],Nat.le_refl _,rfl,.nil _ _,by simp [value]⟩
  | cons b xs ih =>
    have first := sense width b xs s
    cases b with
    | true =>
      refine ⟨1,false::xs,by simp,rfl,?_,?_⟩
      · simpa [value] using first
      · simp [value,ones] <;> omega
    | false =>
      simp at first
      obtain ⟨k,ys,bound,len,tail,h⟩ := ih (writeBit s xs.length true)
      refine ⟨k+1,true::ys,by simp; omega,by simp [len],?_,?_⟩
      · have eq : value (false::xs) = 0 ↔ value xs = 0 := by simp [value] <;> omega
        simp only [eq]
        have last : load (true::ys) s = load ys (writeBit s xs.length true) := by
          simp [load,len]
        rw [last]
        simpa [Nat.add_comm] using first.append tail
      · by_cases zero : value xs = 0
        · simp [zero] at h
          simp [value,zero,h.1,h.2,List.replicate_succ]
        · simp [zero] at h
          have pos : value xs > 0 := Nat.pos_of_ne_zero zero
          simp only [value,ones,Bool.toNat_false,Bool.toNat_true,Nat.zero_add]
          rw [if_neg (by omega)]
          omega

theorem decjz_count (xs : List Bool) (ne : xs ≠ []) (s : Memory) :
    ∃ k ys e, 0 < k ∧ k ≤ 2*xs.length ∧ ys.length = xs.length ∧
      Steps (wires xs.length) k (entry xs.length) (load xs s) (.terminal e) (load ys s) ∧
      (if value xs = 0 then e = .zero ∧ value ys = 0 ∧ k = 2*xs.length
       else e = .next ∧ value ys + 1 = value xs ∧ k + ones xs = ones ys + 2) := by
  obtain ⟨k,ys,bound,len,path,h⟩ := scan_count xs.length xs s
  have width : 0 < xs.length := List.length_pos_iff.mpr ne
  by_cases zero : value xs = 0
  · simp [zero] at h path
    obtain ⟨rfl,rfl⟩ := h
    have undo := restore xs.length xs.length (Nat.le_refl _) s
    rw [up,if_pos width,up,if_neg (Nat.lt_irrefl _)] at undo
    refine ⟨2*xs.length,List.replicate xs.length false,.zero,by omega,by omega,by simp,?_,?_⟩
    · rw [show 2*xs.length = xs.length+xs.length by omega]
      exact path.append undo
    · simp [zero]
      induction xs.length with
      | zero => rfl
      | succ n ih => simp [List.replicate_succ,value,ih]
  · simp [zero] at path h
    exact ⟨k,ys,.next,h.1,by omega,len,path,by simp [zero,h.2]⟩

/-- Telescoping the population count gives the exact closed-loop cost.
The subtract-free equality avoids truncated-natural subtraction. -/
theorem countdown_count (xs : List Bool) (ne : xs ≠ []) (s : Memory) :
    ∃ k ys,
      Steps (feedbackWires xs.length) k (entry xs.length) (load xs s)
        (.terminal .zero) (load ys s) ∧
      ys.length = xs.length ∧ value ys = 0 ∧
      k + ones xs = 2*value xs + 2*xs.length := by
  generalize hv : value xs = n
  induction n using Nat.strongRecOn generalizing xs with
  | ind n ih =>
    obtain ⟨k,ys,e,pos,bound,len,path,result⟩ := decjz_count xs ne s
    have closed := feedback_trace path
    by_cases zero : n=0
    · simp [hv,zero] at result
      obtain ⟨rfl,val,clock⟩ := result
      have start : feedback xs.length (entry xs.length) = entry xs.length := by
        cases xs <;> rfl
      rw [start] at closed
      have oz := ones_zero xs (by omega)
      exact ⟨k,ys,closed,len,val,by omega⟩
    · simp [hv,zero] at result
      obtain ⟨rfl,val,clock⟩ := result
      have ney : ys ≠ [] := by intro h; subst ys; cases xs <;> simp_all
      have start : feedback xs.length (entry xs.length) = entry xs.length := by
        cases xs <;> rfl
      rw [start] at closed
      change Steps (feedbackWires xs.length) k (entry xs.length) (load xs s)
        (entry xs.length) (load ys s) at closed
      obtain ⟨l,z,tail,zlen,zval,exactCost⟩ := ih (value ys) (by omega) ys ney rfl
      rw [len] at tail exactCost zlen
      exact ⟨k+l,z,closed.append tail,zlen,zval,by omega⟩

/-- Determinism and absence of outgoing terminal steps make every
completed physical-primitive trace have the same length and endpoint. -/
theorem stopped_trace_unique {wire : Wire Nat Exit}
    {k l : Nat} {p q r : Pos Nat Exit} {s t u : Memory}
    (a : Steps wire k p s q t) (b : Steps wire l p s r u)
    (ha : step wire q t = none) (hb : step wire r u = none) :
    k = l ∧ q = r ∧ t = u := by
  induction a generalizing l r u with
  | nil =>
    cases b with
    | nil => simp
    | more h _ => rw [ha] at h; contradiction
  | @more n p s p₁ s₁ p₂ s₂ move tail ih =>
    cases b with
    | nil => rw [hb] at move; contradiction
    | @more m _ _ q v _ _ move' tail' =>
      rw [move] at move'
      have heq := Option.some.inj move'
      injection heq with hp hs
      subst q
      subst v
      obtain ⟨rfl,rfl,rfl⟩ := ih tail' ha hb
      exact ⟨rfl,rfl,rfl⟩

theorem terminal_trace_unique {wire : Wire Nat Exit}
    {k l : Nat} {p : Pos Nat Exit} {s t u : Memory} {e f : Exit}
    (a : Steps wire k p s (.terminal e) t)
    (b : Steps wire l p s (.terminal f) u) :
    k = l ∧ e = f ∧ t = u := by
  obtain ⟨h,eq,store⟩ := stopped_trace_unique a b rfl rfl
  exact ⟨h,Pos.terminal.inj eq,store⟩

theorem every_countdown_terminal (xs : List Bool) (ne : xs ≠ []) (s t : Memory)
    {k : Nat} {e : Exit}
    (h : Steps (feedbackWires xs.length) k (entry xs.length) (load xs s)
      (.terminal e) t) :
    e = .zero ∧ k + ones xs = 2*value xs + 2*xs.length ∧
    ∃ ys, ys.length = xs.length ∧ value ys = 0 ∧ t = load ys s := by
  obtain ⟨l,ys,trace,len,zero,cost⟩ := countdown_count xs ne s
  obtain ⟨rfl,rfl,rfl⟩ := terminal_trace_unique h trace
  exact ⟨rfl,cost,ys,len,zero,rfl⟩

#print axioms terminal_trace_unique
#print axioms every_countdown_terminal
#print axioms scan_count
#print axioms decjz_count
#print axioms countdown_count
end MarbleRelay.OneBarrel.Decjz
