import OneBarrelNetwork
import SelectorFlow
import BatchRelay

/-!
# A single barrel with any positive number of helpers

Replace the track from the sorter's helper outlet to the helper phase
lever by a binary selector. Its other outlet leads back to the barrel.
All m helpers use the same material. Their identities play no role.

Collapse a trip through the selector only when the selected marble
emerges. Everything up to that event, including a partially completed
return inherited from another call, is represented by the sorting
stage. A helper committed to the barrel has no other possible contact
before the next tip. Arrival there may be delayed arbitrarily. At a tip
we check the full sequence of loads, including every proper prefix.

The two races, at the common barrel and inside the selector, have
independent schedules. The model assumes finite lossless deliveries,
material separation, retained lever positions and a self-resetting
barrel. It contains no clock, geometric model or control over gravity.
-/

namespace MarbleRelay.OneBarrel.Group

open Selector
variable {m : Nat}

/-- An observation can end at the first selected output or at a standstill.
    The definition imposes neither the final counts nor a reset. -/
structure Observation (m : Nat) where
  last : Flow.State
  contacts : Nat
  path : Flow.Path (Flow.start m) contacts last
  stop : 0 < last.bag .selected ∨ Flow.Terminal last

/-- Every legal prefix still has a finite completion. In particular an
    unfinished return cannot obstruct a subsequent through request. -/
theorem remaining (pos : 0 < m) {k : Nat} {s : Flow.State}
    (prefixPath : Flow.Path (Flow.start m) k s) :
    ∃ n, Flow.Drains (Flow.finish m) n s := by
  have suffix {a b t : Flow.State} {i j : Nat}
      (path : Flow.Path a i b) (all : Flow.Drains t j a) : ∃ n, Flow.Drains t n b := by
    induction path generalizing j with
    | nil => exact ⟨_,all⟩
    | more step _ ih =>
      cases all with
      | done stop => exact (stop _ step).elim
      | more _ next => exact ih (next _ step)
  obtain ⟨_,all⟩ := Flow.all_orders m pos
  exact suffix prefixPath all

theorem possible (pos : 0 < m) : Nonempty (Observation m) := by
  have endPath {a t : Flow.State} {n : Nat} (all : Flow.Drains t n a) :
      Flow.Path a n t ∧ Flow.Terminal t := by
    induction all with
    | done halt => exact ⟨.nil _,halt⟩
    | more enabled _ ih =>
      obtain ⟨s,step⟩ := enabled
      obtain ⟨path,halt⟩ := ih s step
      exact ⟨.more step path,halt⟩
  obtain ⟨n,all⟩ := Flow.all_orders m pos
  obtain ⟨path,halt⟩ := endPath all
  exact ⟨⟨_,n,path,.inr halt⟩⟩

theorem finish (pos : 0 < m) (o : Observation m) :
    o.last = Flow.finish m := by
  rcases o.stop with out | stuck
  · exact Flow.selection_last pos o.path out
  obtain ⟨_,all⟩ := remaining pos o.path
  generalize eq : o.last = s at all stuck
  cases all with
  | done => rfl
  | more enabled _ =>
    obtain ⟨y,h⟩ := enabled
    exact (stuck y h).elim

/-- A schedule records orders of arrival, never a switch response. -/
structure Schedule (m : Nat) where
  priority : Order
  arrivals : Nat → Batch.Stream m
  selector : Nat → Observation m

theorem schedules (pos : 0 < m) : Nonempty (Schedule m) := by
  obtain ⟨o⟩ := possible pos
  exact ⟨⟨fun _ => false,fun _ => Batch.standard m,fun _ => o⟩⟩

/-- Read the two output counts. A wrong split cannot make a valid move.
    The separate finish proof also identifies every final orientation. -/
def send (o : Observation m) (s : Room) : Option Room :=
  match s.helper with
  | .sorter =>
    if o.last.bag .selected = 1 ∧ o.last.bag .barrel + 1 = m then
      some {s with helper := .phase}
    else none
  | _ => moveH s

theorem send_eq (pos : 0 < m) (o : Observation m) (s : Room) :
    send o s = moveH s := by
  have counts : o.last.bag .selected = 1 ∧ o.last.bag .barrel + 1 = m := by
    rw [finish pos o]
    exact ⟨rfl,Nat.sub_add_cancel pos⟩
  unfold send
  rw [if_pos counts]
  cases e : s.helper <;> try rfl
  rw [moveH,e]

/-- The only release rule in this device is the supplied barrel law.
    Both meetings use the very same barrel. -/
def event (tip : Batch.Trigger) (d : Schedule m) (i : Nat) (s : Room) : Option Room :=
  match s.control,s.helper with
  | .barrel,.barrel =>
    if Batch.fill tip 0 0 (d.arrivals i).balls then
      some {s with control := .sorter, helper := .sorter}
    else none
  | _,_ => if d.priority i then (send (d.selector i) s).or (moveC s)
           else (moveC s).or (send (d.selector i) s)

variable {tip : Batch.Trigger}

theorem event_eq (pos : 0 < m) (ok : Batch.Exact tip m) (d : Schedule m)
    (i : Nat) (s : Room) : event tip d i s = tick s (d.priority i) := by
  simp only [event, Batch.release ok, if_true, send_eq pos, tick]
  rfl

def walk (tip : Batch.Trigger) (d : Schedule m) : Nat → Nat → Room → Option Receipt
  | 0, _, s => collect s
  | k+1, i, s => if stopped s then collect s else
      (event tip d i s).bind (walk tip d k (i+1))

theorem walk_eq (pos : 0 < m) (ok : Batch.Exact tip m) (d : Schedule m)
    (k i : Nat) (s : Room) :
    walk tip d k i s = follow (fun j => d.priority (i+j)) k s := by
  induction k generalizing i s with
  | zero => rfl
  | succ k ih =>
    rw [walk,follow,event_eq pos ok]
    cases stopped s with
    | true => rfl
    | false =>
      simp only [Bool.false_eq_true,if_false,Nat.add_zero]
      cases tick s (d.priority i) with
      | none => rfl
      | some t =>
        simp only [Option.bind_some,ih,Nat.add_assoc,Nat.add_comm 1]

def device (tip : Batch.Trigger) : Device (Schedule m) := fun d => walk tip d 14 0

theorem works (pos : 0 < m) (ok : Batch.Exact tip m) :
    Works (device (m := m) tip) := by
  intro d l b r
  rw [device,walk_eq pos ok]
  exact relay _ _ _ _

theorem universal (pos : 0 < m) (ok : Batch.Exact tip m)
    (d : Nat → Delay Int (Schedule m)) {n : Nat} (M : Cocke.Machine n)
    {t : Cocke.Ordinary.Config n} {r : Nat} (b : Cocke.Ordinary.Bounded t r) :
    Interprets M (device tip) d t r :=
  transfer M (works pos ok) d b

/-- Choose the batch size and hardware before seeing any program. -/
theorem additive {threshold heavy light : Nat} (hp : 0 < light)
    (mass : light ≤ heavy) (hold : heavy < threshold) :
    ∃ m, 0 < m ∧ Nonempty (Schedule m) ∧
      ∀ (d : Nat → Delay Int (Schedule m)) {n : Nat} (M : Cocke.Machine n)
        {t : Cocke.Ordinary.Config n} {r : Nat}, Cocke.Ordinary.Bounded t r →
        Interprets M (device (Batch.additive threshold heavy light)) d t r := by
  obtain ⟨m,_,pos,ok,_⟩ := Batch.design hp mass hold
  exact ⟨m,pos,schedules pos,fun d _ M _ _ b => universal pos ok d M b⟩

#print axioms remaining
#print axioms possible
#print axioms finish
#print axioms schedules
#print axioms send_eq
#print axioms event_eq
#print axioms walk_eq
#print axioms works
#print axioms universal
#print axioms additive
end MarbleRelay.OneBarrel.Group
