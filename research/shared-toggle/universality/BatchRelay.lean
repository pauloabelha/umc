import Distribution
import RelayNetwork

/-!
# A relay for any positive number of helpers

The only question asked of a barrel is whether the *whole* group is
present. A proper prefix must wait. The order of arrival at each barrel
and the order after the first sorter may all differ. Between the barrels
the control bypasses the levers. Every helper reaches the second barrel
after visiting a finite chain of levers or taking a bypass. Thus no
departure there can precede the last lever contact.

This is a model of reliable finite deliveries. The orders describe
interleaving at the components, with no prediction of rolling times,
missed pickups, overtaking, jams or the spacing of a burst.
-/
open FixedNeighbor
namespace MarbleRelay.Batch
open Marble

/-- One control and m helpers, in any order. -/
structure Stream (m : Nat) where
  balls : List Marble
  one : balls.count control = 1
  many : balls.count helper = m

def standard (m : Nat) : Stream m :=
  ⟨control :: List.replicate m helper, by simp [List.count_replicate],
    by simp⟩

abbrev Trigger := Nat → Nat → Bool

def Exact (tip : Trigger) (m : Nat) : Prop :=
  ∀ p n, p ≤ 1 → n ≤ m → (tip p n = true ↔ p = 1 ∧ n = m)

/-- A premature release or an incomplete tip fails the check. -/
def fill (tip : Trigger) (p n : Nat) : List Marble → Bool
  | [] => tip p n
  | .control :: xs => !tip p n && fill tip (p+1) n xs
  | helper :: xs => !tip p n && fill tip p (n+1) xs

variable {m r : Nat} {tip : Trigger}

theorem release (ok : Exact tip m) (xs : Stream m) :
    fill tip 0 0 xs.balls = true := by
  have part (ys : List Marble) (p n : Nat)
      (c : p + ys.count control = 1) (h : n + ys.count helper = m) :
      fill tip p n ys = true := by
    induction ys generalizing p n with
    | nil =>
      simp only [List.count_nil,Nat.add_zero] at c h
      exact (ok p n (by omega) (by omega)).mpr ⟨c,h⟩
    | cons a ys ih =>
      have step : tip p n = false := by
        cases e : tip p n with
        | false => rfl
        | true =>
          have both := (ok p n (by omega) (by omega)).mp e
          cases a <;> simp at c h <;> omega
      cases a <;> simp at c h <;>
        simp only [fill,step,Bool.not_false,Bool.true_and] <;> apply ih <;> omega
  exact part _ _ _ (by simp [xs.one]) (by simp [xs.many])

/-- Between the two barrels the control goes straight to B.
    Each helper takes the route selected at each successive lever.
    The arms of the data lever both deliver helpers to B. -/
def route : List Marble → List Bool → Bool → List Bool × Bool
  | [], bits, b => (bits,b)
  | .control :: xs, bits, b => route xs bits b
  | helper :: xs, bits, b =>
    let z := distribute bits b
    route xs z.1 z.2

theorem routed (xs : List Marble) (bits : List Bool) (b : Bool) :
    route xs bits b = repeatHelpers (xs.count helper) bits b := by
  induction xs generalizing bits b with
  | nil => rfl
  | cons a xs ih => cases a <;> simp [route,ih,repeatHelpers]

/-- Each lever has two ordinary outputs. A bank of length r passes an
    odd number of helpers and resets all r distributor positions. -/
def Suitable (m r : Nat) : Prop :=
  ∃ k, m = 2^r * (2*k+1)

theorem restored (size : Suitable m r) (xs : Stream m) (bits : List Bool)
    (len : bits.length = r) (b : Bool) :
    route xs.balls bits b = (bits,!b) := by
  obtain ⟨k,eq⟩ := size
  rw [routed, xs.many, distribute_many, eq, ← len, halve]
  simp only [split, pairs]

structure OrderAtSite (m : Nat) where
  first : Stream m
  sorted : Stream m
  second : Stream m
  homeFirst : Bool

/-- After B, the control may leave while one or more helpers are still
    returning. Those helpers have no path to the data lever before A
    tips again. On an ordinary read an outstanding return can finish. -/
def visit (ta tb : Trigger) (o : OrderAtSite m) (bits : List Bool)
    (line b pending : Bool) : Option (Receipt × List Bool) :=
  if line then
    if fill ta 0 0 o.first.balls then
      let z := route o.sorted.balls bits b
      if fill tb 0 0 o.second.balls then
        some (⟨2,z.2,!o.homeFirst⟩,z.1)
      else none
    else none
  else
    match lever b with
    | (.arm side,next) => some (⟨side.toNat,next,pending && !o.homeFirst⟩,bits)
    | _ => none

/-- A complete call has the same observable history at the boundary
    as the two-marble room. The entire bank is part of the conclusion. -/
theorem same {ta tb : Trigger} (a : Exact ta m) (c : Exact tb m)
    (size : Suitable m r) (o : OrderAtSite m) (bits : List Bool) (len : bits.length = r)
    (line b pending : Bool) :
    visit ta tb o bits line b pending =
      (follow (fun _ => o.homeFirst) 9 (start line b pending)).map (fun z => (z,bits)) := by
  have exit (l x p homeFirst : Bool) :
      follow (fun _ => homeFirst) 9 (start l x p) =
      some ⟨answer l x,!x,(l || p) && !homeFirst⟩ := by
    cases l <;> cases x <;> cases p <;> cases homeFirst <;> decide
  rw [exit]
  cases line
  · cases b <;> rfl
  · simp only [visit, if_true, release a, release c, restored size _ _ len]
    rfl

variable {C T : Type} [DecidableEq C]

/-- A schedule records the three streams and any unrelated returns
    completed since the previous visit. -/
structure Plan (C : Type) (m : Nat) where
  order : OrderAtSite m
  arrived : Returns C

/-- A concrete schedule witnesses that the order quantifier is inhabited. -/
def defaultPlan (C : Type) (m : Nat) : Plan C m :=
  ⟨⟨standard m, standard m, standard m, true⟩,fun _ _ => true⟩

def delay (o : Plan C m) : Delay C :=
  ⟨fun _ => o.order.homeFirst, o.arrived⟩

/-- All distributor banks may start in arbitrary orientations. A failure
    to restore even one of their bits prevents reuse of this call. -/
def pass (ta tb : Trigger) (bank : C → Nat → List Bool)
    (w : Wire C T) (o : Plan C m) (x : State C T) : Option (State C T) :=
  match x.pos with
  | .terminal _ => none
  | .inlet c p =>
    let i := p / 2
    let s := settle x.returning (delay o)
    let call := visit ta tb o.order (bank c i) (p % 2 == 1) ((x.bits c).read 1024 i) (s c i)
    call.bind fun (y,rest) =>
      if rest = bank c i then
        some ⟨w c i y.channel, replace x.bits c ((x.bits c).put 1024 i y.bit),
          mark s c i y.pending⟩
      else none

def run (ta tb : Trigger) (bank : C → Nat → List Bool) (w : Wire C T)
    (d : Nat → Plan C m) : Nat → State C T → Option (State C T)
  | 0, x => some x
  | k+1, x => (pass ta tb bank w (d 0) x).bind
      (run ta tb bank w (fun j => d (j+1)) k)

/-- A single equality transports the fixed interpreter, finite boards
    and direct compiler. It includes the locations of pending returns. -/
theorem network {ta tb : Trigger} (a : Exact ta m) (c : Exact tb m)
    (size : Suitable m r) (bank : C → Nat → List Bool) (len : ∀ x i, (bank x i).length = r)
    (w : Wire C T) (d : Nat → Plan C m) (k : Nat) (x : State C T) :
    run ta tb bank w d k x = MarbleRelay.run w (fun j => delay (d j)) k x := by
  have one (o : Plan C m) (u : State C T) :
      pass ta tb bank w o u = MarbleRelay.pass w (delay o) u := by
    obtain ⟨q,bits,ret⟩ := u
    cases q with
    | terminal => rfl
    | inlet y p =>
      simp only [pass, MarbleRelay.pass, same a c size o.order _ (len y (p/2)), delay]
      cases follow (fun _ => o.order.homeFirst) 9
        (start (p % 2 == 1) ((bits y).read 1024 (p/2))
          (settle ret ⟨fun _ => o.order.homeFirst, o.arrived⟩ y (p/2))) <;> simp
  induction k generalizing x d with
  | zero => rfl
  | succ k ih =>
    rw [run,MarbleRelay.run,one]
    cases MarbleRelay.pass w (delay (d 0)) x with
    | none => rfl
    | some y => exact ih _ y

def additive (threshold heavy light : Nat) : Trigger :=
  fun p n => decide (threshold ≤ p * heavy + n * light)

/-- For identical additive barrels one can choose all hardware sizes
    before the program and input. An empirical release table satisfying
    Exact is sufficient for network even if the load law is different. -/
theorem design {threshold heavy light : Nat}
    (pos : 0 < light) (mass : light ≤ heavy) (room : heavy < threshold) :
    ∃ m r, 0 < m ∧ Exact (additive threshold heavy light) m ∧ Suitable m r := by
  obtain ⟨h,ok⟩ := threshold_exact pos mass room
  obtain ⟨r,k,factor,_⟩ := odd_delivery _ h
  exact ⟨_,r,h,fun p n hp hn => by simp only [additive, decide_eq_true_eq,ok p n hp hn],
    k,factor⟩

open FixedNeighbor.SignedReplay Seven

/-- One fixed wiring, with an arbitrary legal batch size. No outside
    decision about the order of deliveries supplies a program bit. -/
theorem universal {ta tb : Trigger} (a : Exact ta m) (c : Exact tb m)
    (size : Suitable m r) (bank : Int → Nat → List Bool) (len : ∀ x i, (bank x i).length = r)
    (d : Nat → Plan Int m) {n : Nat} (M : Cocke.Machine n) {t : Cocke.Ordinary.Config n}
    {radius : Nat} (b : Cocke.Ordinary.Bounded t radius) :
    let tape := (loadMachine M t radius).config.tape
    let go := fun k => run ta tb bank lineWire d k (ready (.inlet 0 13) (lineStore tape))
    let ends := fun y => ∃ k z, go k = some z ∧ z.pos = .terminal .halt ∧ lineRead z.bits = y
    (stops M t ↔ ∃ y, ends y) ∧
    (∀ f, result M t f ↔ ∃ y, ends y ∧ Decodes y (report f)) ∧
    (¬ stops M t ↔ ∀ k, ∃ z, go k = some z) := by
  simp only [network a c size bank len]
  exact MarbleRelay.universal M (fun i => delay (d i)) b

#print axioms release
#print axioms routed
#print axioms restored
#print axioms same
#print axioms network
#print axioms design
#print axioms universal
end MarbleRelay.Batch
