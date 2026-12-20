import Paths

/-!
# Selecting a production by counting punctuation

A letter y sends the head left in state 1. It restores the marked suffix,
passes the intervening blanks, and turns at the preceding punctuation pair.
State 2 then paints the whole span on its way back. The next y therefore
finds the preceding pair. The final separator A starts the copy phase.
-/

open FixedNeighbor.SignedReplay
namespace Seven
open Mode

private theorem blanks_binary (g : Nat) : Binary (zs g) := by
  intro x hx
  exact Or.inl (List.mem_replicate.mp hx).2

private theorem block_binary {x : Sym} (hx : x = 0 ∨ x = 2)
    (j : Nat) {b : W} (hb : Binary b) : Binary ([x,2] ++ zs j ++ b) := by
  intro a ha
  rcases List.mem_append.mp ha with hw | hw
  · rcases List.mem_append.mp hw with hy | hy
    · simp only [List.mem_cons, List.not_mem_nil, or_false] at hy
      rcases hy with rfl | rfl
      · exact hx
      · exact Or.inr rfl
    · exact blanks_binary j a hy
  · exact hb a hw

private theorem binary_append {a b : W} (ha : Binary a) (hb : Binary b) :
    Binary (a ++ b) := by
  intro x hx
  exact (List.mem_append.mp hx).elim (ha x) (hb x)

/-- A sequence of punctuation blocks contains only the two unmarked digits. -/
theorem Skip.binary {n : Nat} {b : W} (h : Skip n b) : Binary b := by
  induction h with
  | nil => simp [Binary]
  | more _ hx j _ ih =>
    rw [List.append_assoc]
    exact binary_append (blanks_binary j) (by simpa [zs] using block_binary hx 0 ih)

/-- State 1 returns every previously painted digit to its original value.
    The continuation handles the empty list without inserting a null step. -/
private theorem restore_left {b : W} (hb : Binary b) (l r : W)
    {u v : W} {q : Mode} (go : Path l s1 (b ++ r) u q v) :
    Path (l ++ b.map paint) s1 r u q v := by
  induction b generalizing l with
  | nil => simpa using go
  | cons a b ih =>
    have tail : Binary b := fun x hx => hb x (List.mem_cons_of_mem _ hx)
    rw [List.map_cons, List.append_cons]
    apply ih tail
    rcases hb a (by simp) with rfl | rfl
    · exact (Path.s1_1 l (b ++ r)).trans go
    · exact (Path.s1_3 l (b ++ r)).trans go

/-- The gap before the painted suffix is still blank on this scan. -/
private theorem blanks_left (g : Nat) (l r : W)
    {u v : W} {q : Mode} (go : Path l s1 (zs g ++ r) u q v) :
    Path (l ++ zs g) s1 r u q v := by
  induction g generalizing r with
  | zero => simpa [zs] using go
  | succ g ih =>
    rw [show zs (g+1) = zs g ++ [0] from List.replicate_succ', ← List.append_assoc]
    refine (Path.s1_0 _ _).trans (ih (0 :: r) ?_)
    simpa only [zs, List.replicate_succ', List.append_assoc, List.singleton_append] using go

/-- State 2 paints the digits 0 and 1 as y and A, respectively. -/
private theorem mark_right {b : W} (hb : Binary b) (l r : W)
    {u v : W} {q : Mode} (go : Path (l ++ b.map paint) s2 r u q v) :
    Path l s2 (b ++ r) u q v := by
  induction b generalizing l with
  | nil => simpa using go
  | cons a b ih =>
    have tail : Binary b := fun x hx => hb x (List.mem_cons_of_mem _ hx)
    rw [List.map_cons, List.append_cons] at go
    rcases hb a (by simp) with rfl | rfl
    · exact (Path.s2_0 l (b ++ r)).trans (ih tail _ go)
    · exact (Path.s2_2 l (b ++ r)).trans (ih tail _ go)

/-- A single y extends the marked region by one punctuation block. -/
private theorem sweep {x : Sym} (hx : x = 0 ∨ x = 2) (j : Nat)
    {b : W} (hb : Binary b) (l r : W) :
    Path (l ++ [x,2] ++ zs j ++ b.map paint) s2 (1 :: r)
      (l ++ ([x,2] ++ zs j ++ b).map paint ++ [1]) s2 r := by
  refine (Path.s2_1 _ _).trans (restore_left hb _ _ (blanks_left j _ _ ?_))
  refine (Path.s1_2 _ _ x).trans ?_
  have finish := mark_right (block_binary hx j hb) l (0 :: r) (Path.s2_0 _ r)
  simpa only [List.append_assoc, List.cons_append, List.nil_append] using finish

/-- Each y accounts for one pair. Complete the scans on the right first,
    then use their entire restored span as the suffix of the last scan. -/
private theorem sweeps {n : Nat} {rest : W} (skip : Skip n rest)
    {x : Sym} (hx : x = 0 ∨ x = 2) (l : W) (g : Nat) (r : W) :
    Path (l ++ [x,2] ++ rest ++ zs g) s2 (ys (n+1) ++ r)
      (l ++ ([x,2] ++ rest).map paint ++ ys (g+(n+1))) s2 r := by
  induction skip generalizing x l r with
  | nil =>
    have first := sweep hx g (b := []) (by simp [Binary]) l r
    simpa only [List.map_append, List.map_nil, List.append_nil, List.append_assoc,
      zs, ys, List.map_replicate, List.replicate_one, List.singleton_append,
      List.replicate_succ' (n := g)] using first
  | @more n w a ha j tail ih =>
    have previous := ih ha (l ++ [x,2] ++ zs j) (1 :: r)
    have ready : Binary ([a,2] ++ w) := by
      simpa [zs] using block_binary ha 0 tail.binary
    have last := sweep hx j (binary_append ready (blanks_binary (g+(n+1)))) l r
    have last' : Path (l ++ [x,2] ++ zs j ++ ([a,2] ++ w).map paint ++ ys (g+(n+1)))
        s2 (1 :: r)
        (l ++ ([x,2] ++ (zs j ++ [a,2] ++ w)).map paint ++ ys (g+(n+1+1))) s2 r := by
      rw [show ys (g+(n+1+1)) = ys (g+(n+1)) ++ [1] from List.replicate_succ']
      simpa only [List.map_append, List.append_assoc, zs, ys, List.map_replicate,
        show paint 0 = 1 from rfl] using last
    have letter : ys (n+1+1) ++ r = ys (n+1) ++ (1 :: r) := by
      rw [show ys (n+1+1) = ys (n+1) ++ [1] from List.replicate_succ',
        List.append_assoc, List.singleton_append]
    rw [letter]
    simpa only [List.append_assoc] using previous.trans last'

/-- The input length k+1 selects the pair to the left of k punctuation
    blocks. The next state scans the suffix beyond the first separator. -/
theorem select {k : Nat} {rest : W} (skip : Skip k rest) (l : W) (g : Nat) (r : W) :
    Path (l ++ [2,2] ++ rest ++ zs g) s2 (ys (k+1) ++ 3 :: r)
      (l ++ ([2,2] ++ rest).map paint ++ ys (g+(k+1)+1)) s6 r := by
  have pass := sweeps skip (x := 2) (.inr rfl) l g (3 :: r)
  rw [show ys (g+(k+1)+1) = ys (g+(k+1)) ++ [1] from List.replicate_succ',
    ← List.append_assoc]
  exact pass.trans (Path.s2_3 _ r)

#print axioms select

end Seven
