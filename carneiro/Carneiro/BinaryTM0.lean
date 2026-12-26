import Mathlib.Computability.PostTuringMachine
import OrdinaryTape

/-!
# Carneiro's binary Post machine → UMC's ordinary binary machine

Mathlib v4.24.0's TM0 writes OR moves. UMC writes AND moves.
A move preserves the current symbol; a write uses a rightward excursion
and a single forced return state. No other tape symbol changes.
-/

namespace Carneiro
open Turing
open Cocke.Ordinary

abbrev Config (n : Nat) := Cocke.Ordinary.Config (n+n)

/-- The left half of the finite control is ordinary, the right half returns
    from the temporary rightward excursion of a write. -/
def normal (q : Fin n) : Fin (n+n) := Fin.castAdd n q
def returning (q : Fin n) : Fin (n+n) := Fin.natAdd n q

variable {n : Nat}

def compile [Inhabited (Fin n)] (M : TM0.Machine Bool (Fin n)) : Cocke.Machine (n+n) :=
  fun q b => Fin.addCases
    (fun p => (M p b).map fun (q', stmt) =>
      match stmt with
      | .move d => ⟨b, match d with | .left => true | .right => false, normal q'⟩
      | .write w => ⟨w, false, returning q'⟩)
    (fun p => some ⟨b, true, normal p⟩) q

/-- Place Mathlib's relative tape at an arbitrary absolute coordinate.
    The source's blank extension is Mathlib's own Tape.nth definition. -/
def place (c : TM0.Cfg Bool (Fin n)) (p : Int) : Config n :=
  ⟨normal c.q, p, fun j => c.Tape.nth (j-p)⟩

def Related (c : TM0.Cfg Bool (Fin n)) (u : Config n) : Prop :=
  ∃ p, u = place c p

@[simp] theorem place_head (c : TM0.Cfg Bool (Fin n)) (p : Int) :
    (place c p).tape (place c p).head = c.Tape.head := by
  simp [place]

/-- Ordinary small-step semantics is exactly the transition table followed by
    the UMC tape update. -/
def next (M : Cocke.Machine m) (u : Cocke.Ordinary.Config m) :
    Option (Cocke.Ordinary.Config m) :=
  (M u.state (u.tape u.head)).map (step u)

private theorem cfg_ext (a b : Config n) (state : a.state = b.state)
    (head : a.head = b.head) (tape : a.tape = b.tape) : a = b := by
  cases a; cases b; simp_all

private theorem move_tape (u : Cocke.Ordinary.Config m) (d : Bool) (q : Fin m) :
    (step u ⟨u.tape u.head, d, q⟩).tape = u.tape := by
  funext j
  by_cases h : j = u.head <;> simp [step, h]

private theorem move_left (c : TM0.Cfg Bool (Fin n)) (p : Int) (q : Fin n) :
    step (place c p) ⟨c.Tape.head, true, normal q⟩ =
      place ⟨q, c.Tape.move .left⟩ (p-1) := by
  have h := move_tape (place c p) true (normal q)
  rw [place_head] at h
  apply cfg_ext
  · rfl
  · simp [step, place]; omega
  · rw [h]
    funext j
    simp only [place, Tape.move_left_nth]
    congr 1; omega

private theorem move_right (c : TM0.Cfg Bool (Fin n)) (p : Int) (q : Fin n) :
    step (place c p) ⟨c.Tape.head, false, normal q⟩ =
      place ⟨q, c.Tape.move .right⟩ (p+1) := by
  have h := move_tape (place c p) false (normal q)
  rw [place_head] at h
  apply cfg_ext
  · rfl
  · rfl
  · rw [h]
    funext j
    simp only [place, Tape.move_right_nth]
    congr 1; omega

private def excursion (c : TM0.Cfg Bool (Fin n)) (p : Int) (q : Fin n) (w : Bool) :
    Config n := step (place c p) ⟨w, false, returning q⟩

private theorem return_endpoint (c : TM0.Cfg Bool (Fin n)) (p : Int) (q : Fin n) (w : Bool) :
    step (excursion c p q w)
      ⟨(excursion c p q w).tape (excursion c p q w).head, true, normal q⟩ =
        place ⟨q, c.Tape.write w⟩ p := by
  have h := move_tape (excursion c p q w) true (normal q)
  apply cfg_ext
  · rfl
  · simp [excursion, step, place]
  · rw [h]
    funext j
    simp only [excursion, step, place, Tape.write_nth]
    by_cases hj : j = p
    · subst j; simp
    · have hj' : j - p ≠ 0 := by omega
      simp [hj, hj']

/-- This is Mathlib's actual refinement interface, not a separate imitation.
    Every source transition is one or two target transitions; a source halt
    is a target halt at the same boundary. -/
theorem respects [Inhabited (Fin n)] (M : TM0.Machine Bool (Fin n)) :
    Turing.Respects (TM0.step M) (next (compile M)) Related := by
  rintro c _ ⟨p, rfl⟩
  cases h : M c.q c.Tape.head with
  | none =>
    simp [TM0.step, next, compile, place, normal, h]
  | some row =>
    obtain ⟨q, stmt⟩ := row
    cases stmt with
    | move d =>
      cases d
      · rw [show TM0.step M c = some ⟨q, c.Tape.move .left⟩ by
          simp [TM0.step, h]]
        refine ⟨place ⟨q, c.Tape.move .left⟩ (p-1), ⟨p-1, rfl⟩,
          Relation.TransGen.single ?_⟩
        change next (compile M) (place c p) = some (place ⟨q, c.Tape.move .left⟩ (p-1))
        simp only [next, show (place c p).state = normal c.q from rfl, place_head,
          compile, normal, Fin.addCases_left, h, Option.map_some]
        exact congrArg some (move_left c p q)
      · rw [show TM0.step M c = some ⟨q, c.Tape.move .right⟩ by
          simp [TM0.step, h]]
        refine ⟨place ⟨q, c.Tape.move .right⟩ (p+1), ⟨p+1, rfl⟩,
          Relation.TransGen.single ?_⟩
        change next (compile M) (place c p) = some (place ⟨q, c.Tape.move .right⟩ (p+1))
        simp only [next, show (place c p).state = normal c.q from rfl, place_head,
          compile, normal, Fin.addCases_left, h, Option.map_some]
        exact congrArg some (move_right c p q)
    | write w =>
      rw [show TM0.step M c = some ⟨q, c.Tape.write w⟩ by simp [TM0.step, h]]
      refine ⟨place ⟨q, c.Tape.write w⟩ p, ⟨p, rfl⟩, ?_⟩
      apply Relation.TransGen.head (b := excursion c p q w)
      · simp [next, compile, place, normal, h, excursion]
      · apply Relation.TransGen.single
        have he : (excursion c p q w).state = returning q := rfl
        unfold next
        rw [he]
        simp only [compile, returning, Fin.addCases_right, Option.map_some, return_endpoint]
        rfl

/-- Exact halting-output correspondence via Carneiro's existing theorem. -/
theorem source_to_ordinary [Inhabited (Fin n)] (M : TM0.Machine Bool (Fin n))
    (c f : TM0.Cfg Bool (Fin n)) (p : Int)
    (h : f ∈ Turing.eval (TM0.step M) c) :
    ∃ u, Related f u ∧ u ∈ Turing.eval (next (compile M)) (place c p) :=
  Turing.tr_eval (respects M) ⟨p, rfl⟩ h

theorem ordinary_to_source [Inhabited (Fin n)] (M : TM0.Machine Bool (Fin n))
    (c : TM0.Cfg Bool (Fin n)) (p : Int) (u : Config n)
    (h : u ∈ Turing.eval (next (compile M)) (place c p)) :
    ∃ f, Related f u ∧ f ∈ Turing.eval (TM0.step M) c :=
  Turing.tr_eval_rev (respects M) ⟨p, rfl⟩ h

#print axioms respects
#print axioms source_to_ordinary
#print axioms ordinary_to_source
end Carneiro
