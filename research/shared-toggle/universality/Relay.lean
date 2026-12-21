/-!
# A single-inlet lever and two tipping barrels

One control marble C travels between sites. Each site has a private
helper H of the other material. A sorter distinguishes the two. The
lever has one mouth. Its law is independent of the marble's material.

A barrel holds either marble alone. With both present it releases the
pair. Treat a release as the availability of both marbles on the outlet
track. Neither order of arrival at the next piece is prescribed.
These are local hypotheses to test on the commercial parts.
-/
namespace MarbleRelay

inductive Marble where
  | control | helper
  deriving DecidableEq, Repr

inductive Place where
  | barrelA | barrelB
  | afterA | afterB
  | mouth
  | arm (right : Bool)
  | out (channel : Nat)
  deriving DecidableEq, Repr

structure Room where
  control : Place
  helper : Place
  bit : Bool
  deriving DecidableEq, Repr

open Place

/-- Physical convention. False is left, true is right. The lever points
    to the last outlet taken. The incoming marble flips it and follows
    the new direction. There is a single mouth, regardless of material. -/
def flip (last : Bool) : Place × Bool := (arm (!last), !last)

/-- The compiler stores the *next* side, the complement of the physical
    position. Translate on entering and leaving the physical lever. -/
def lever (next : Bool) : Place × Bool :=
  let (side, last) := flip (!next)
  (side, !last)

/-- The four type-sensitive pieces are after A, after B and on the two
    arms. Each fixed output has a single destination. -/
def advance : Place → Marble → Bool → Option (Place × Bool)
  | mouth, _, b => some (lever b)
  | afterA, .control, b => some (barrelB,b)
  | afterA, .helper, b => some (mouth,b)
  | arm side, .control, b => some (out side.toNat,b)
  | arm _, .helper, b => some (barrelB,b)
  | afterB, .control, b => some (out 2,b)
  | afterB, .helper, b => some (barrelA,b)
  | _, _, _ => none

/-- All visitors obey the same rule. After a left exit the next marble
    exits right, and conversely. No operation can read without flipping. -/
theorem alternates (last : Bool) (m : Marble) :
    advance mouth m (!last) = some (arm (!last), last) := by
  cases last <;> rfl

/-- A tip is enabled only by the full pair. Otherwise either moving
    marble may be next. A choice cannot stall an enabled marble. -/
def tick (s : Room) (helperFirst : Bool) : Option Room :=
  match s.control, s.helper with
  | barrelA, barrelA => some ⟨afterA,afterA,s.bit⟩
  | barrelB, barrelB => some ⟨afterB,afterB,s.bit⟩
  | _, _ =>
    let c := (advance s.control .control s.bit).map fun z => Room.mk z.1 s.helper z.2
    let h := (advance s.helper .helper s.bit).map fun z => Room.mk s.control z.1 z.2
    if helperFirst then h.or c else c.or h

/-- A helper still on its return from B may finish before the next
    visit or wait until the returning control reaches this site. -/
def home (pending : Bool) := if pending then afterB else barrelA

def start (line b pending : Bool) : Room :=
  ⟨if line then barrelA else mouth, home pending, b⟩

structure Receipt where
  channel : Nat
  bit : Bool
  pending : Bool
  deriving DecidableEq, Repr

/-- Stop on the first exit of the control. Never silently restore a
    helper. Any helper outside the return path at that instant fails. -/
def collect (channel : Nat) (s : Room) : Option Receipt :=
  match s.helper with
  | barrelA => some ⟨channel,s.bit,false⟩
  | afterB => some ⟨channel,s.bit,true⟩
  | _ => none

abbrev Order := Nat → Bool

def follow (order : Order) : Nat → Room → Option Receipt
  | 0, s => match s.control with
    | out e => collect e s
    | _ => none
  | k+1, s => match s.control with
    | out e => collect e s
    | _ => (tick s (order 0)).bind fun t => follow (fun i => order (i+1)) k t

def answer (line b : Bool) : Nat := if line then 2 else b.toNat

/-- Enumerate the full tree of first exits. No enabled order is pruned. -/
def safe (e : Nat) (b : Bool) : Nat → Room → Bool
  | k, s =>
    match s.control with
    | out j => match collect j s with
      | some r => decide (r.channel = e ∧ r.bit = b)
      | none => false
    | _ => match k with
      | 0 => false
      | n+1 =>
        match tick s false, tick s true with
        | some a, some h => safe e b n a && safe e b n h
        | _, _ => false

theorem check (line b pending : Bool) :
    safe (answer line b) (!b) 9 (start line b pending) = true := by
  cases line <;> cases b <;> cases pending <;> decide

private theorem done {s : Room} {k e j : Nat} {b : Bool} (order : Order)
    (exit : s.control = out j) (ok : safe e b k s = true) :
    ∃ p, follow order k s = some ⟨e,b,p⟩ := by
  have good : (match collect j s with
      | some r => decide (r.channel = e ∧ r.bit = b)
      | none => false) = true := by
    cases k <;> rw [safe, exit] at ok <;> exact ok
  cases h : collect j s with
  | none => rw [h] at good; cases good
  | some r =>
    obtain ⟨x,y,p⟩ := r
    rw [h] at good
    have two : decide (x = e ∧ y = b) = true := good
    obtain ⟨rfl,rfl⟩ := of_decide_eq_true two
    refine ⟨p, ?_⟩
    cases k <;> rw [follow,exit] <;> exact h

private theorem both {a b : Bool} (h : (a && b) = true) : a = true ∧ b = true := by
  cases a <;> cases b <;> cases h
  exact ⟨rfl,rfl⟩

theorem sound {s : Room} {k e : Nat} {b : Bool} (order : Order)
    (ok : safe e b k s = true) :
    ∃ p, follow order k s = some ⟨e,b,p⟩ := by
  induction k generalizing s order with
  | zero =>
    cases x : s.control with
    | out j => exact done order x ok
    | _ => rw [safe,x] at ok; cases ok
  | succ n ih =>
    have next (a h : Option Room)
        (yes : (match a,h with
          | some c, some t => safe e b n c && safe e b n t
          | _, _ => false) = true) (ha : tick s false = a) (hh : tick s true = h) :
        ∃ p, (tick s (order 0)).bind (follow (fun i => order (i+1)) n) =
            some ⟨e,b,p⟩ := by
      cases a with
      | none => cases yes
      | some c =>
        cases h with
        | none => cases yes
        | some t =>
          obtain ⟨sc,st⟩ := both (a := safe e b n c) (b := safe e b n t) yes
          cases x : order 0 with
          | false => rw [ha]; exact ih _ sc
          | true => rw [hh]; exact ih _ st
    cases x : s.control with
    | out j => exact done order x ok
    | _ =>
      rw [safe,x] at ok
      rw [follow,x]
      exact next _ _ ok rfl rfl

/-- The same control marble returns in at most nine events. A pending
    helper is already committed to A, with no further lever contact. -/
theorem relay (line b pending : Bool) (order : Order) :
    ∃ p, follow order 9 (start line b pending) = some ⟨answer line b,!b,p⟩ :=
  sound order (check line b pending)

#print axioms alternates
#print axioms check
#print axioms sound
#print axioms relay
end MarbleRelay
