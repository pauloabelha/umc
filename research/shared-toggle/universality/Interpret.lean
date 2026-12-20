import Book
import Select
import Copy
import Sound

/-!
# One tag deletion, down to the table

Observe the machine *before* reading the separator A of the next live
letter. With this choice an ordinary rule and the stop rule share a
single copy theorem. The stop marker is just three consecutive separators.
-/
open FixedNeighbor.SignedReplay
namespace Seven
open Mode
variable {α : Type} [DecidableEq α] (P : Cocke.Tag α)

theorem pack_append (w v : List α) : items P (w ++ v) = items P w ++ items P v :=
  List.flatMap_append

theorem pack_cons (a : α) (w : List α) :
    items P (a::w) = 3 :: (ys (code P a) ++ items P w) := rfl

private theorem pass_second (l r : W) (g m : Nat) (pos : 0 < m) :
    Path (l ++ zs g) s7 (ys m ++ r) (l ++ zs (g+m)) s7 r := by
  cases m with
  | zero => exact (Nat.lt_irrefl _ pos).elim
  | succ m =>
    clear pos
    induction m generalizing g with
    | zero =>
      have p := Path.s7_1 (l ++ zs g) r
      rw [show zs (g+1) = zs g ++ [0] from List.replicate_succ', ← List.append_assoc]
      exact p
    | succ m ih =>
      have p := Path.s7_1 (l ++ zs g) (ys (m+1) ++ r)
      have e := ih (g+1)
      rw [show zs (g+1) = zs g ++ [0] from List.replicate_succ',
        ← List.append_assoc, show g+1+(m+1) = g+(m+1+1) from Nat.add_right_comm g 1 (m+1)] at e
      rw [show ys (m+1+1) = 1 :: ys (m+1) from List.replicate_succ, List.cons_append]
      exact p.trans e

/-- Each deleted pair leaves a larger blank gap. No address computation
    takes place on the network. This number is used only by the proof. -/
def gap (g : Nat) (a b : α) := g + 1 + code P a + 1 + code P b

/-- The tail may contain the raw terminal marker as well as ordinary data. -/
theorem pair_path (g : Nat) (a b : α) {r : W} (hr : Data r) :
    Path (book P ++ zs g) s7 (items P [a,b] ++ r)
      (book P ++ zs (gap P g a b)) s7 (r ++ production P a) := by
  obtain ⟨l, rest, u, bookEq, prod, valid, skip⟩ := locate P a
  let v := ys (code P b) ++ r
  have hv : Data v := by
    intro x hx
    rcases List.mem_append.mp hx with h | h
    · exact .inl (List.mem_replicate.mp h).2
    · exact hr x h
  let span := g + 1 + code P a + 1
  have start := Path.s7_3 (book P ++ zs g) (ys (code P a) ++ 3 :: v)
  have seek := select skip (l ++ [2,2] ++ frag u) (g+1) v
  rw [Nat.sub_add_cancel (code_pos P a), ← bookEq] at seek
  have emit := copy l skip.binary valid hv span
  rw [← bookEq, ← prod] at emit
  have last := pass_second (book P) (r ++ production P a) span (code P b) (code_pos P b)
  have m : Path (book P ++ zs g ++ [0]) s2 (ys (code P a) ++ 3 :: v)
      (book P ++ zs (gap P g a b)) s7 (r ++ production P a) := by
    rw [List.append_assoc, show zs g ++ [0] = zs (g+1) from List.replicate_succ'.symm]
    refine seek.trans (emit.trans ?_)
    rw [show v ++ production P a = ys (code P b) ++ (r ++ production P a) from
      List.append_assoc ..]
    exact last
  simpa only [v, pack_cons, show items P [] = [] from rfl, List.append_nil,
    List.cons_append, List.append_assoc] using start.trans m

/-- At a valid code, the book interpreter appends the actual production. -/
theorem ordinary {a : α} (live : a ≠ P.stop) (b : α) (v : List α) (g : Nat) :
    Path (book P ++ zs g) s7 (items P (a::b::v))
      (book P ++ zs (gap P g a b)) s7 (items P (v ++ P.rule a)) := by
  have p := pair_path P g a b (items_data P v)
  rw [production, if_neg live, ← pack_append, ← pack_append] at p
  exact p

/-- A checkpoint relative to the stationary program. -/
def atWord (w : List α) (g : Nat) := cfg (book P ++ zs g) s7 (items P w)

theorem compose {c d f : Config} {n m : Nat}
    (first : SourceRun n c d) (last : SourceRun m d f) : SourceRun (n + m) c f := by
  induction first with
  | nil => simpa using last
  | more act _ ih => rw [Nat.succ_add]; exact .more act (ih last)

/-- A run of k tag steps forces at least k ordinary table moves. -/
theorem interpret {k : Nat} {u v : List α} (run : Cocke.Steps P k u v) (g : Nat) :
    ∃ h m, k ≤ m ∧ SourceRun m (atWord P u g) (atWord P v h) := by
  induction run generalizing g with
  | nil => exact ⟨g, 0, Nat.le_refl _, .nil _⟩
  | @more a b xs t k live _ ih =>
    obtain ⟨n, start⟩ := (ordinary P live b xs g).sound
    obtain ⟨h, m, bound, tail⟩ := ih (gap P g a b)
    exact ⟨h, n+1+m, by omega, compose start tail⟩

#print axioms pass_second
#print axioms pair_path
#print axioms interpret
end Seven
