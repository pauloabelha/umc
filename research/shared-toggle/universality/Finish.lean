import Interpret
import Read
import CockeMachine

/-!
# The last production

The three consecutive A's are emitted at the right edge. The remaining
protected pairs rotate past this marker exactly once. The accumulated
output is read in the original order. No unverified condition on the
terminal data word is carried into the machine theorem.
-/
open FixedNeighbor.SignedReplay
namespace Seven
open Mode
variable {α : Type} [DecidableEq α] (P : Cocke.Tag α)

private theorem data_join {a b : W} (ha : Data a) (hb : Data b) : Data (a ++ b) := by
  intro x hx
  exact (List.mem_append.mp hx).elim (ha x) (hb x)

private theorem data_mark : Data [3,3,3] := by simp [Data]

/-- Once the marker itself reaches the head the remaining data are safe. -/
theorem final_scan (l : W) {r : W} (hr : Data r) :
    Path l s7 ([3,3,3] ++ r) (l ++ [0]) s3 ([1,3] ++ r ++ [3]) := by
  have scan := sweep (l ++ [0] ++ [1]) (r := 3 :: r)
    (by intro x hx; exact (List.mem_cons.mp hx).elim Or.inr (hr x))
  exact (Path.s7_3 l (3 :: 3 :: r)).trans
    ((Path.s2_3 _ (3 :: r)).trans (scan.trans (Path.s3_1 _ _)))

/-- Generalize over the already copied suffix. This makes the order of
    terminal letters, including repeated equal letters, explicit. -/
theorem drain (xs : List α)
    (stable : ∀ x ∈ xs, x ≠ P.stop ∧ P.rule x = [x,x])
    (g : Nat) {t : W} (ht : Data t) :
    ∃ h, Path (book P ++ zs g) s7 (items P (Cocke.paired xs) ++ [3,3,3] ++ t)
      (book P ++ zs h ++ [0]) s3 ([1,3] ++ t ++ items P (Cocke.paired xs) ++ [3]) := by
  induction xs generalizing g t with
  | nil =>
    refine ⟨g, ?_⟩
    simpa only [Cocke.paired, List.flatMap_nil, items, List.nil_append, List.append_nil]
      using final_scan (book P ++ zs g) ht
  | cons x xs ih =>
    obtain ⟨live, rule⟩ := stable x List.mem_cons_self
    have hd := data_join (data_join (items_data P (Cocke.paired xs)) data_mark) ht
    have p := pair_path P g x x hd
    rw [production, if_neg live, rule] at p
    obtain ⟨h, q⟩ := ih (fun y hy => stable y (List.mem_cons_of_mem _ hy))
      (gap P g x x) (data_join ht (items_data P [x,x]))
    refine ⟨h, ?_⟩
    have split : Cocke.paired (x::xs) = [x,x] ++ Cocke.paired xs := rfl
    rw [split, pack_append]
    simp only [List.append_assoc] at p q ⊢
    exact p.trans q

/-- A stop pair actually writes the delimiter. It is not an externally
    detected signal. The last path ends on the table's unique halt row. -/
theorem finish (xs : List α)
    (stable : ∀ x ∈ xs, x ≠ P.stop ∧ P.rule x = [x,x]) (g : Nat) :
    ∃ h, Path (book P ++ zs g) s7 (items P (P.stop::P.stop::Cocke.paired xs))
      (book P ++ zs h ++ [0]) s3 ([1,3] ++ items P (Cocke.paired xs) ++ [3]) := by
  have first := pair_path P g P.stop P.stop (items_data P (Cocke.paired xs))
  rw [production, if_pos rfl, ← pack_append] at first
  obtain ⟨h, last⟩ := drain P xs stable (gap P g P.stop P.stop)
    (t := []) (by simp [Data])
  simp only [List.append_nil] at last
  exact ⟨h, first.trans last⟩

variable {n : Nat} (M : Cocke.Machine n)

/-- Encoded final data, without the final nonblank end marker. -/
def answer (f : Cocke.Config n) (g : Nat) : W :=
  book (Cocke.compiler M) ++ zs g ++ [1,3] ++
    items (Cocke.compiler M) (Cocke.paired (Cocke.payload f))

def launch (c : Cocke.Config n) : Config :=
  atWord (Cocke.compiler M) (Cocke.word c) 0

theorem run_to_answer {c f : Cocke.Config n} {k : Nat}
    (run : Cocke.Trace M k c f) (stop : M f.state f.read = none) :
    ∃ g m t, SourceRun m (launch M c) t ∧ instruction (output t) = none ∧
      t.tape = tape (answer M f g ++ [3]) := by
  obtain ⟨_, _, p⟩ := Cocke.macro_trace run
  obtain ⟨_, q⟩ := Cocke.macro_halt stop
  obtain ⟨g, _, _, init⟩ := interpret _ (p.trans q) 0
  obtain ⟨h, path⟩ := finish _ _ (Cocke.payload_stable M f) g
  obtain ⟨_, last⟩ := path.sound
  refine ⟨h+1, _, _, compose init last, cfg_halt _ _, ?_⟩
  simp only [cfg, answer, show zs (h+1) = zs h ++ [0] from List.replicate_succ',
    List.append_assoc]

#print axioms finish
#print axioms run_to_answer
end Seven
