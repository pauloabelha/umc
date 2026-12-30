import Line
import UniversalRead

/-!
# One fixed UMC graph interprets every binary Turing machine

The universal reader inspects addresses 0,1,... . A blank after a data
symbol ends the reading. On actual halting outputs such a blank always
exists. The reader needs neither the transition table nor the running time.

There is no universality premise. The quantification is over an arbitrary
finite number of states, a transition table, a two-way binary tape and
an initial bound on that tape's nonblank cells. Output includes the
state and the entire tape relative to the final head.
-/
open FixedNeighbor FixedNeighbor.SignedReplay
namespace Seven
open Cocke.Ordinary (Bounded Matches Run)
variable {n : Nat} (M : Cocke.Machine n)
variable {t : Cocke.Ordinary.Config n} {r : Nat}

abbrev Answer := Nat × Bool × Nat × Nat
def report (f : Cocke.Config n) : Answer := (f.state.val, f.read, f.left, f.right)

/-- A finite probe. Increase k until the first blank after the header. -/
def probe (y : Tape) (k : Nat) : Option Answer :=
  if y k = 0 ∧ (1 : Sym) ∈ sample y k then readUniversal (sample y k) else none

def Decodes (y : Tape) (z : Answer) : Prop := ∃ k, probe y k = some z

private theorem report_inj {f f' : Cocke.Config n} (e : report f = report f') : f = f' := by
  obtain ⟨q,b,l,v⟩ := f
  obtain ⟨q',b',l',v'⟩ := f'
  simp only [report, Prod.mk.injEq] at e
  obtain ⟨eq,rfl,rfl,rfl⟩ := e
  rw [Fin.ext eq]

theorem read_enough (f : Cocke.Config n) (g k : Nat)
    (long : (body M f g ++ [3]).length ≤ k) :
    readUniversal (sample (outTape M f g) k) = some (report f) := by
  rw [sample_output, sample_tape _ k long]
  exact readUniversal_ok M f g _

private theorem suffices_to_read {g k : Nat} {w : W} (symbols : Data w)
    (zero : tape (zs g ++ w) k = 0) (seen : (1 : Sym) ∈ sample (tape (zs g ++ w)) k) :
    (zs g ++ w).length ≤ k := by
  obtain ⟨i, mark⟩ := List.mem_ofFn.mp seen
  have seenData : g ≤ i.val := by
    apply Nat.le_of_not_lt
    intro early
    have e : i.val < (zs g).length := by simpa only [List.length_replicate] using early
    change tape (zs g ++ w) i.val = 1 at mark
    rw [tape_nat, List.getElem?_append_left e, List.getElem?_eq_getElem e,
      List.getElem_replicate] at mark
    cases mark
  apply Nat.le_of_not_lt
  intro short
  rw [tape_inside _ _ short, List.getElem_append_right (by
    rw [List.length_replicate]; exact Nat.le_trans seenData (Nat.le_of_lt i.isLt))] at zero
  have idx : k - (zs g).length < w.length := by simp only [List.length_append, List.length_replicate] at short ⊢; omega
  have h := symbols _ (List.getElem_mem idx)
  rw [zero] at h
  rcases h with h|h <;> cases h

/-- The complete block is decidably recognizable. No too-short observation
    can yield a spurious answer, even if it ends at a pair boundary. -/
theorem canonical (f : Cocke.Config n) (g : Nat) (z : Answer) :
    Decodes (outTape M f g) z ↔ report f = z := by
  let rest := [1,3] ++ items (Cocke.compiler M) (Cocke.paired (Cocke.payload f)) ++ [3]
  have format : body M f g ++ [3] = zs g ++ rest := by
    simp only [body, rest, List.append_assoc]
  have letters : Data rest := by
    intro x hx
    rcases List.mem_append.mp hx with hm | hm
    · rcases List.mem_append.mp hm with hm | hm
      · simpa using hm
      · exact items_data _ _ _ hm
    · exact .inr (List.mem_singleton.mp hm)
  constructor
  · rintro ⟨k, ok⟩
    unfold probe at ok
    split at ok
    · rename_i guard
      rw [output_at, sample_output, format] at guard
      have long := suffices_to_read letters guard.1 guard.2
      rw [← format] at long
      rw [read_enough M f g k long] at ok
      exact Option.some.inj ok
    · cases ok
  · rintro rfl
    let k := (body M f g ++ [3]).length
    refine ⟨k, ?_⟩
    have blank : outTape M f g k = 0 := by
      rw [output_at]
      exact tape_outside _ _ (.inr (Int.le_refl _))
    have mark : (1 : Sym) ∈ sample (outTape M f g) k := by
      rw [sample_output, sample_tape _ k (Nat.le_refl _)]
      simp [body]
    rw [probe, if_pos ⟨blank,mark⟩]
    exact read_enough M f g _ (Nat.le_refl _)

/-- Plain termination on the ordinary tape has no readout premise. -/
def stops (u : Cocke.Ordinary.Config n) : Prop :=
  ∃ k v, Run M k u v ∧ M v.state (v.tape v.head) = none

theorem domain (b : Bounded t r) : stops M t ↔ ∃ f, result M t f := by
  constructor
  · rintro ⟨k, v, path, last⟩
    obtain ⟨f, _, matchTape⟩ := path.to_trace (Cocke.Ordinary.matches_encode b)
    exact ⟨f, k, v, path, last, matchTape⟩
  · rintro ⟨_, k, v, path, last, _⟩
    exact ⟨k, v, path, last⟩

/-- The fixed initial port, raw termination, and exact output theorem.
    In the last clause the graph is displayed explicitly. -/
theorem universal (b : Bounded t r) :
    let a := loadMachine M t r
    lineInlet a.config = .inlet 0 123 ∧
    (stops M t ↔ ∃ y, UnboundedResult a.config y) ∧
    (∀ f, result M t f ↔
      ∃ y, UnboundedResult a.config y ∧ Decodes y (report f)) ∧
    (¬ stops M t ↔ ∀ k, ∃ p s, Steps lineWire k (.inlet 0 123)
      (lineStore a.config.tape) p s) := by
  refine ⟨fixed_start M t r, (domain M b).trans (halting M b), ?_,
    (not_congr (domain M b)).trans (divergence M b)⟩
  intro f
  constructor
  · intro run
    obtain ⟨g, line, _⟩ := simulate M b run
    exact ⟨_, line, (canonical M f g _).mpr rfl⟩
  · rintro ⟨y, line, decoded⟩
    obtain ⟨u, g, run, rfl⟩ := reflect M b line
    exact report_inj ((canonical M u g _).mp decoded) ▸ run

/-- Any successful finite interval gives the same full configuration
    using the single finite reader and the board's actual right edge. -/
theorem finite_universal (b : Bounded t r) (f : Cocke.Config n) :
    result M t f ↔ ∃ lo hi y, BoardResult (loadMachine M t r) lo hi y ∧
      readUniversal (sample y (hi.toNat + 1)) = some (report f) := by
  constructor
  · intro run
    obtain ⟨g, _, larger⟩ := simulate M b run
    obtain ⟨lo, hi, h⟩ := larger.some_board
    exact ⟨lo, hi, _, h, read_enough M f g _ (window M f g h)⟩
  · rintro ⟨lo, hi, y, h, eq⟩
    have line := (main_theorem (loadMachine M t r) y).2.1.mpr ⟨lo,hi,h⟩
    obtain ⟨u, g, run, rfl⟩ := reflect M b line
    rw [read_enough M u g _ (window M u g h)] at eq
    exact report_inj (Option.some.inj eq) ▸ run

#print axioms canonical
#print axioms universal
#print axioms finite_universal
end Seven
