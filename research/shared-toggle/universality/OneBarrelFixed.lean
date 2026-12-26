import OneBarrelSimulation
import Full

/-! Fixed interpreter and finite-interval specializations of the barrel network. -/
open FixedNeighbor FixedNeighbor.SignedReplay
namespace MarbleRelay.OneBarrel

variable {D : Type} {v : Device D}

def Board (v : Device D) (d : Nat → Delay (Address lo hi) D) (a : Start) (y : Tape) : Prop :=
  lo ≤ a.lo ∧ a.hi ≤ hi ∧
  ∃ fit : Fits lo hi a.config, ∃ k z,
    run v (signedWire lo hi) d k (ready (actualInlet a.config fit)
      (initStore (load a.image))) = some z ∧ z.pos = .terminal .halt ∧ readTape z.bits = y

theorem board_iff (ok : Works v) (d : Nat → Delay (Address lo hi) D) (a : Start) (y : Tape) :
    Board v d a y ↔ BoardResult a lo hi y := by
  unfold Board BoardResult
  refine and_congr_right fun _ => and_congr_right fun _ => exists_congr fun _ => ?_
  exact observe ok _ _ _ _ (fun s => readTape s = y)

theorem extend (ok : Works v) {d : Nat → Delay (Address l h) D}
    (d' : Nat → Delay (Address lo hi) D) {a : Start} {y : Tape}
    (done : Board v d a y) (left : lo ≤ l) (right : h ≤ hi) : Board v d' a y :=
  (board_iff ok d' _ _).mpr (((board_iff ok d _ _).mp done).extend left right)

open Seven
variable {n : Nat} (M : Cocke.Machine n) {t : Cocke.Ordinary.Config n} {r : Nat}

/-- The same fixed inscription, decoder and launch as the original UMC.
    Termination is observed separately from successful decoding. -/
def Interprets (v : Device D) (d : Nat → Delay Int D) (t : Cocke.Ordinary.Config n)
    (r : Nat) : Prop :=
  let a := loadMachine M t r
  let go := fun k => run v lineWire d k (ready (.inlet 0 13) (lineStore a.config.tape))
  let ends := fun y => ∃ k z, go k = some z ∧ z.pos = .terminal .halt ∧ lineRead z.bits = y
  (stops M t ↔ ∃ y, ends y) ∧
  (∀ f, result M t f ↔ ∃ y, ends y ∧ Decodes y (report f)) ∧
  (¬ stops M t ↔ ∀ k, ∃ z, go k = some z)

theorem transfer (ok : Works v) (d : Nat → Delay Int D) (b : Cocke.Ordinary.Bounded t r) :
    Interprets M v d t r := by
  obtain ⟨start,halt,output,forever⟩ := Seven.universal M b
  unfold Interprets
  have same (y : Tape) :
      (∃ k z, run v lineWire d k (ready (.inlet 0 13)
          (lineStore (loadMachine M t r).config.tape)) = some z ∧
        z.pos = .terminal .halt ∧ lineRead z.bits = y) ↔
      ∃ k s, Steps lineWire k (.inlet 0 13) (lineStore (loadMachine M t r).config.tape)
        (.terminal .halt) s ∧ lineRead s = y :=
    observe ok lineWire d (ready (.inlet 0 13) _) (.terminal .halt) (fun s => lineRead s = y)
  simp only [same, live ok]
  simp only [UnboundedResult, start] at halt output
  exact ⟨halt,output,forever⟩

theorem universal (d : Nat → Delay Int Order) (b : Cocke.Ordinary.Bounded t r) :
    Interprets M pair d t r :=
  transfer M pair_works d b

theorem finite_universal (ok : Works v) (d : ∀ lo hi, Nat → Delay (Address lo hi) D)
    (b : Cocke.Ordinary.Bounded t r) (f : Cocke.Config n) :
    result M t f ↔ ∃ lo hi y, Board v (d lo hi) (loadMachine M t r) y ∧
      readUniversal (sample y (hi.toNat + 1)) = some (report f) := by
  simp only [board_iff ok]
  exact Seven.finite_universal M b f

#print axioms board_iff
#print axioms extend
#print axioms transfer
#print axioms universal
#print axioms finite_universal
end MarbleRelay.OneBarrel
