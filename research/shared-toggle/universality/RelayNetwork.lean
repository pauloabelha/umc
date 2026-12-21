import Relay
import Full
import Direct

/-!
# A single travelling control marble, with helpers confined to their sites

A call consists of contacts inside one room and the fixed track to the
next room. Locally each helper has only two possible positions at a
checkpoint, waiting at A or on the return from B. While another site
is active, the only possible motion of this helper is to finish returning.
No input port, state update or destination is supplied by the schedule.
-/

open FixedNeighbor FixedNeighbor.SignedReplay
namespace MarbleRelay

abbrev Returns (C : Type) := C → Nat → Bool

structure State (C T : Type) where
  pos : Pos C T
  bits : Store C
  returning : Returns C

/-- The relative order of local arrivals may change at each event.
    Unrelated returns may also finish between visits. -/
structure Delay (C : Type) where
  priority : Order
  arrived : Returns C

variable {C T : Type} [DecidableEq C]

def settle (s : Returns C) (d : Delay C) : Returns C :=
  fun c i => s c i && !(d.arrived c i)

def mark (s : Returns C) (c : C) (i : Nat) (pending : Bool) : Returns C :=
  fun a j => if a = c ∧ j = i then pending else s a j

/-- The only choice of a wire is by the observed exit of the control
    marble. Failure to reach a reusable first exit yields no successor. -/
def pass (w : Wire C T) (d : Delay C) (x : State C T) : Option (State C T) :=
  match x.pos with
  | .terminal _ => none
  | .inlet c p =>
    let i := p / 2
    let s := settle x.returning d
    let entry := start (p % 2 == 1) ((x.bits c).read 1024 i) (s c i)
    (follow d.priority 9 entry).map fun y =>
      ⟨w c i y.channel, replace x.bits c ((x.bits c).put 1024 i y.bit),
        mark s c i y.pending⟩

def run (w : Wire C T) (d : Nat → Delay C) : Nat → State C T → Option (State C T)
  | 0, x => some x
  | k+1, x => (pass w (d 0) x).bind (run w (fun j => d (j+1)) k)

theorem passage (w : Wire C T) (d : Delay C) (x : State C T) :
    (pass w d x).map (fun y => (y.pos,y.bits)) = step w x.pos x.bits := by
  obtain ⟨p,b,r⟩ := x
  cases p with
  | terminal => rfl
  | inlet c p =>
    obtain ⟨u,h⟩ := relay (p % 2 == 1) ((b c).read 1024 (p/2))
      (settle r d c (p/2)) d.priority
    simp only [pass,h,Option.map_some,step,outlet,changed,answer]
    cases (b c).read 1024 (p/2) <;> rfl

/-- Every schedule sees the very same complete store and position at
    every checkpoint. Existence of the next contact follows from the
    local release proof, even if the helper is still returning. -/
theorem project (w : Wire C T) (d : Nat → Delay C) (k : Nat)
    (x : State C T) (q : Pos C T) (t : Store C) :
    (∃ r, run w d k x = some ⟨q,t,r⟩) ↔ Steps w k x.pos x.bits q t := by
  induction k generalizing d x with
  | zero =>
    obtain ⟨p,b,h⟩ := x
    constructor
    · rintro ⟨r,eq⟩
      cases eq
      exact .nil _ _
    · intro path
      cases path
      exact ⟨_,rfl⟩
  | succ k ih =>
    have one := passage w (d 0) x
    simp only [run]
    cases e : pass w (d 0) x with
    | none =>
      rw [e] at one
      constructor
      · rintro ⟨_,h⟩
        cases h
      · intro h
        cases h with
        | more move _ => rw [← one] at move; cases move
    | some y =>
      rw [e] at one
      simp only [Option.bind_some, ih]
      constructor
      · exact fun path => .more one.symm path
      · intro h
        cases h with
        | more move rest =>
          have eq := Option.some.inj (one.trans move)
          obtain ⟨rfl,rfl⟩ := Prod.mk.inj eq
          exact rest

def ready (p : Pos C T) (s : Store C) : State C T := ⟨p,s,fun _ _ => false⟩

theorem observe (w : Wire C T) (d : Nat → Delay C) (x : State C T)
    (q : Pos C T) (P : Store C → Prop) :
    (∃ k y, run w d k x = some y ∧ y.pos = q ∧ P y.bits) ↔
    ∃ k t, Steps w k x.pos x.bits q t ∧ P t := by
  constructor
  · rintro ⟨k,⟨p,t,r⟩,h,eq,out⟩
    change p = q at eq
    subst p
    exact ⟨k,t,(project w d k x q t).mp ⟨r,h⟩,out⟩
  · rintro ⟨k,t,path,out⟩
    obtain ⟨r,h⟩ := (project w d k x q t).mpr path
    exact ⟨k,_,h,rfl,out⟩

theorem live (w : Wire C T) (d : Nat → Delay C) (x : State C T) :
    (∀ k, ∃ y, run w d k x = some y) ↔
    ∀ k, ∃ q t, Steps w k x.pos x.bits q t := by
  apply forall_congr'
  intro k
  simp only [← project w d k x]
  constructor
  · rintro ⟨⟨p,b,r⟩,h⟩
    exact ⟨p,b,r,h⟩
  · rintro ⟨p,b,r,h⟩
    exact ⟨_,h⟩

/-- A fixed line. The program is loaded on the tape. -/
def Line (d : Nat → Delay Int) (a : Start) (y : Tape) : Prop :=
  ∃ k z, run lineWire d k (ready (.inlet 0 13) (lineStore a.config.tape)) = some z ∧
    z.pos = .terminal .halt ∧ lineRead z.bits = y

/-- The end cells still distinguish overflow from a successful halt. -/
def Board (d : Nat → Delay (Address lo hi)) (a : Start) (y : Tape) : Prop :=
  lo ≤ a.lo ∧ a.hi ≤ hi ∧
  ∃ fit : Fits lo hi a.config, ∃ k z,
    run (signedWire lo hi) d k (ready (actualInlet a.config fit)
      (initStore (load a.image))) = some z ∧ z.pos = .terminal .halt ∧ readTape z.bits = y

theorem board_iff (d : Nat → Delay (Address lo hi)) (a : Start) (y : Tape) :
    Board d a y ↔ BoardResult a lo hi y := by
  unfold Board BoardResult
  refine and_congr_right fun _ => and_congr_right fun _ => exists_congr fun _ => ?_
  exact observe _ _ _ _ (fun t => readTape t = y)

/-- Enlarging the board may change all arrival orders. -/
theorem extend {d : Nat → Delay (Address l h)} (d' : Nat → Delay (Address lo hi))
    {a : Start} {y : Tape} (ok : Board d a y) (left : lo ≤ l) (right : h ≤ hi) :
    Board d' a y :=
  (board_iff d' _ _).mpr (((board_iff d _ _).mp ok).extend left right)

open Seven
variable {n : Nat} (M : Cocke.Machine n) {t : Cocke.Ordinary.Config n} {r : Nat}

/-- For every choice of local event orders, the same fixed wiring
    recognizes halting, recovers the whole result and reflects divergence. -/
theorem universal (d : Nat → Delay Int) (b : Cocke.Ordinary.Bounded t r) :
    let a := loadMachine M t r
    (stops M t ↔ ∃ y, Line d a y) ∧
    (∀ f, result M t f ↔ ∃ y, Line d a y ∧ Decodes y (report f)) ∧
    (¬ stops M t ↔ ∀ k, ∃ z, run lineWire d k
      (ready (.inlet 0 13) (lineStore a.config.tape)) = some z) := by
  obtain ⟨start,halt,output,forever⟩ := Seven.universal M b
  have same (y : Tape) :
      Line d (loadMachine M t r) y ↔ UnboundedResult (loadMachine M t r).config y := by
    unfold Line UnboundedResult
    rw [start]
    exact observe _ _ _ _ (fun t => lineRead t = y)
  simp only [same, live]
  exact ⟨halt,output,forever⟩

theorem finite_universal (d : ∀ lo hi, Nat → Delay (Address lo hi))
    (b : Cocke.Ordinary.Bounded t r) (f : Cocke.Config n) :
    result M t f ↔ ∃ lo hi y, Board (d lo hi) (loadMachine M t r) y ∧
      readUniversal (sample y (hi.toNat + 1)) = some (report f) := by
  simp only [board_iff]
  exact Seven.finite_universal M b f

/-- For the direct compiler the sink also identifies the absolute head. -/
theorem direct (d : Nat → Delay (Direct.Cell (2*n))) (c f : Cocke.Ordinary.Config n) :
    (∃ j, Cocke.Ordinary.Run M j c f ∧ M f.state (f.tape f.head) = none) ↔
      ∃ k z, run (Direct.board M) d k (ready (Direct.inlet c) (Direct.memory c.tape)) =
        some z ∧ z.pos = Direct.sink f ∧ Direct.inspect z.bits = f.tape := by
  rw [Direct.universal, Direct.observed]
  exact (observe (Direct.board M) d (ready (Direct.inlet c) (Direct.memory c.tape))
    (Direct.sink f) (fun s => Direct.inspect s = f.tape)).symm

#print axioms passage
#print axioms project
#print axioms observe
#print axioms live
#print axioms board_iff
#print axioms extend
#print axioms universal
#print axioms finite_universal
#print axioms direct
end MarbleRelay
