import OneBarrel
import Passage
import Full
import Direct

/-!
# Replacing every switch by a room with one tipping barrel

At a checkpoint the logical memory is accompanied by the physical
return stage of every helper. While the control visits other sites,
an inactive helper can advance along its fixed return path. The delay
data never choose a direction, a new bit or a destination.

The same substitution works on the fixed interpreter, finite intervals
with overflow ports, and the program-specific direct compiler.
-/

open FixedNeighbor FixedNeighbor.SignedReplay
namespace MarbleRelay.OneBarrel

/-- The only autonomous activity of an inactive room is the last part
    of a helper's return. Completing it restores its private lever. -/
def idle : ReturnStage → ReturnStage
  | .sorting => .resetting
  | _ => .waiting

def parked (b : Bool) (p : ReturnStage) : Room :=
  ⟨.out 2,(home p).1,b,false,(home p).2⟩

theorem idle_step (b : Bool) (p : ReturnStage) :
    (moveH (parked b p)).getD (parked b p) = parked b (idle p) := by
  cases p <;> rfl

theorem home_after_two (r : ReturnStage) : idle (idle r) = .waiting := by
  cases r <;> rfl

def rest (p : ReturnStage) : Nat → ReturnStage
  | 0 => p
  | 1 => idle p
  | _+2 => idle (idle p)

abbrev Device (D : Type) := D → Room → Option Receipt

variable {D C T : Type} [DecidableEq C]

def Works (v : Device D) : Prop :=
  ∀ d l b r, ∃ p, v d (start l b r) = some ⟨answer l b,!b,p⟩

def pair : Device Order := fun d => follow d 14

theorem pair_works : Works pair := fun d l b r => relay l b r d

structure State (C T : Type) where
  pos : Pos C T
  bits : Store C
  stages : C → Nat → ReturnStage

structure Delay (C D : Type) where
  localOrder : D
  elapsed : C → Nat → Nat

def ready (p : Pos C T) (s : Store C) : State C T := ⟨p,s,fun _ _ => .waiting⟩

/-- Every successor wire is selected by the observed control exit. -/
def pass (v : Device D) (w : Wire C T) (x : State C T) (d : Delay C D) : Option (State C T) :=
  match x.pos with
  | .terminal _ => none
  | .inlet c p =>
    let i := p / 2
    let stage := fun a j => rest (x.stages a j) (d.elapsed a j)
    let entry := start (p % 2 == 1) ((x.bits c).read 1024 i) (stage c i)
    (v d.localOrder entry).map fun y =>
      ⟨w c i y.channel, replace x.bits c ((x.bits c).put 1024 i y.bit),
        fun a j => if a = c ∧ j = i then y.stage else stage a j⟩

variable {v : Device D}

def contract (ok : Works v) (w : Wire C T) :
    Passage.Contract w (State C T) (Delay C D) where
  observe := fun x => (x.pos,x.bits)
  pass := pass v w
  local_law := by
    rintro ⟨p,b,r⟩ d
    cases p with
    | terminal => rfl
    | inlet c p =>
      obtain ⟨z,h⟩ := ok d.localOrder (p % 2 == 1) ((b c).read 1024 (p/2))
        (rest (r c (p/2)) (d.elapsed c (p/2)))
      simp only [pass,h,Option.map_some,step,outlet,changed,answer]
      cases (b c).read 1024 (p/2) <;> rfl

/-- The runner knows only the device, the wires and the schedule. -/
def run (v : Device D) (w : Wire C T) (d : Nat → Delay C D) :=
  Passage.iterate (pass v w) d

/-- Erase the unfinished returns. The two descriptions agree at *every*
    call boundary, including the last one. -/
theorem project (ok : Works v) (w : Wire C T) (d : Nat → Delay C D) (k : Nat)
    (x : State C T) (q : Pos C T) (s : Store C) :
    (run v w d k x).map (fun z => (z.pos,z.bits)) = some (q,s) ↔
    Steps w k x.pos x.bits q s :=
  Passage.project (contract ok w) d k x q s

/-- The same wiring may use different group sizes and schedules. Even
    the initial return stages may differ. The complete visible traces
    agree, with failure to take another step recorded by `none`. -/
theorem agreement {E : Type} {u : Device E} (hv : Works v) (hu : Works u)
    (w : Wire C T) (d : Nat → Delay C D) (e : Nat → Delay C E)
    (k : Nat) (x y : State C T) (pos : x.pos = y.pos) (bits : x.bits = y.bits) :
    (run v w d k x).map (fun z => (z.pos,z.bits)) =
    (run u w e k y).map (fun z => (z.pos,z.bits)) := by
  apply Option.ext
  rintro ⟨q,s⟩
  rw [project hv, project hu, pos, bits]

/-- Lift a visible path without guessing where any helper ends up. -/
theorem lift (ok : Works v) {w : Wire C T} (d : Nat → Delay C D) (x : State C T)
    {k : Nat} {q : Pos C T} {s : Store C} (path : Steps w k x.pos x.bits q s) :
    ∃ y, run v w d k x = some y ∧ y.pos = q ∧ y.bits = s := by
  simpa only [Option.map_eq_some_iff, Prod.mk.injEq] using
    (project ok w d k x q s).mpr path

theorem observe (ok : Works v) (w : Wire C T) (d : Nat → Delay C D) (x : State C T)
    (q : Pos C T) (P : Store C → Prop) :
    (∃ k y, run v w d k x = some y ∧ y.pos = q ∧ P y.bits) ↔
    ∃ k s, Steps w k x.pos x.bits q s ∧ P s := by
  constructor
  · rintro ⟨k,y,h,rfl,out⟩
    exact ⟨k,y.bits,(project ok w d k x _ _).mp (by rw [h]; rfl),out⟩
  · rintro ⟨k,s,path,out⟩
    obtain ⟨y,h,atExit,rfl⟩ := lift ok d x path
    exact ⟨k,y,h,atExit,out⟩

theorem live (ok : Works v) (w : Wire C T) (d : Nat → Delay C D) (x : State C T) :
    (∀ k, ∃ y, run v w d k x = some y) ↔
    ∀ k, ∃ q s, Steps w k x.pos x.bits q s := by
  apply forall_congr'
  intro k
  simp only [← project ok w d k x]
  constructor
  · rintro ⟨y,h⟩
    exact ⟨y.pos,y.bits,by rw [h]; rfl⟩
  · rintro ⟨q,s,h⟩
    obtain ⟨y,ok',_⟩ := Option.map_eq_some_iff.mp h
    exact ⟨y,ok'⟩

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

theorem direct (ok : Works v) (d : Nat → Delay (Direct.Cell (2*n)) D)
    (c f : Cocke.Ordinary.Config n) :
    (∃ j, Cocke.Ordinary.Run M j c f ∧ M f.state (f.tape f.head) = none) ↔
      ∃ k z, run v (Direct.board M) d k (ready (Direct.inlet c) (Direct.memory c.tape)) =
        some z ∧ z.pos = Direct.sink f ∧ Direct.inspect z.bits = f.tape := by
  rw [Direct.universal, Direct.observed]
  exact (observe ok (Direct.board M) d (ready (Direct.inlet c) (Direct.memory c.tape))
    (Direct.sink f) (fun s => Direct.inspect s = f.tape)).symm

/-- A nonhalting direct program admits every finite number of calls.
    This also rules out a run that simply gets stuck before its sink. -/
theorem direct_divergence (ok : Works v) (d : Nat → Delay (Direct.Cell (2*n)) D)
    (c : Cocke.Ordinary.Config n) :
    (¬ ∃ j f, Cocke.Ordinary.Run M j c f ∧ M f.state (f.tape f.head) = none) ↔
      ∀ k, ∃ z, run v (Direct.board M) d k
        (ready (Direct.inlet c) (Direct.memory c.tape)) = some z := by
  rw [live ok]
  exact Direct.divergence M c

#print axioms agreement
#print axioms lift
#print axioms direct_divergence
#print axioms idle_step
#print axioms home_after_two
#print axioms pair_works
#print axioms project
#print axioms observe
#print axioms live
#print axioms board_iff
#print axioms extend
#print axioms transfer
#print axioms universal
#print axioms finite_universal
#print axioms direct
end MarbleRelay.OneBarrel
