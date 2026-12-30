import Travellers
import Full

/-!
End-to-end connection from the ordinary binary tape machine to the two
travellers on a fixed strip. There are exactly 492 logical switch addresses
per integer position. Tree padding used by the reference evaluator is
eliminated by a pointwise store relation. The final observation reads
the first traveller's copy of the two data sites in each cell.

The route to this theorem uses the fixed graph and source compiler from
the earlier UMC development. The old one-barrel simulation is not used as
a model for the new paired device.
-/
namespace Traveller492
open FixedNeighbor FixedNeighbor.SignedReplay
open Travellers (Logical Data Destination Schedule)

/-- Active-address facts reused from the 492-switch budget proof. -/
def Active : Pos Int Stop → Prop
  | .terminal _ => True
  | .inlet _ p => p / 2 < 492

theorem entry (x : Int) (q : Nat) (hq : q < 7) :
    Active (.inlet x inlets[q]!) := by
  have h := minsky_inlet_inside q hq
  change inlets[q]! / 2 < 492
  omega

theorem link (x : Int) (p : Nat) : Active (lineLinks x p) := by
  unfold lineLinks
  split <;> first | exact entry _ _ (by decide) | exact True.intro

theorem wire (x : Int) (i branch : Nat) : Active (lineWire x i branch) := by
  unfold lineWire compile resolve
  split
  · change _ / 2 < 492
    omega
  · exact link _ _

def full : Tree Bool → Nat → Bool
  | .leaf _, n => n == 1
  | .node l r, n => n % 2 == 0 && full l (n/2) && full r (n/2)

/-- A write changes precisely one coordinate of a full tree. -/
theorem tree_put (b : Tree Bool) (n : Nat) (h : full b n = true)
    (i : Nat) (hi : i < n) (x : Bool) :
    full (b.put (n/2) i x) n = true ∧
    ∀ j, j < n →
      (b.put (n/2) i x).read (n/2) j = if i = j then x else b.read (n/2) j := by
  induction b generalizing n i with
  | leaf y =>
    simp [full] at h
    subst n
    refine ⟨rfl,?_⟩
    intro j hj
    rw [if_pos (show i = j from by omega)]
    rfl
  | node l r ihl ihr =>
    simp [full] at h
    obtain ⟨⟨even,left⟩,right⟩ := h
    by_cases lo : i < n/2
    · obtain ⟨ok,change⟩ := ihl _ left i lo
      rw [Tree.put,if_pos lo]
      refine ⟨by simp [full,even,ok,right],?_⟩
      intro j hj
      by_cases low : j < n/2
      · simp only [Tree.read,if_pos low,change j low]
      · simp only [Tree.read,if_neg low, if_neg (show i ≠ j from by omega)]
    · obtain ⟨ok,change⟩ := ihr _ right (i-n/2) (by omega)
      rw [Tree.put,if_neg lo]
      refine ⟨by simp [full,even,left,ok],?_⟩
      intro j hj
      by_cases low : j < n/2
      · simp only [Tree.read,if_pos low,if_neg (show i ≠ j from by omega)]
      · have e : (i-n/2=j-n/2) ↔ i=j := by omega
        simp only [Tree.read,if_neg low, change (j-n/2) (by omega),e]

def Good (s : Store Int) : Prop := ∀ c, full (s c) 512 = true

set_option maxRecDepth 5000 in
set_option maxHeartbeats 4000000 in
theorem good_start (a : Tape) : Good (lineStore a) := by
  intro c
  unfold lineStore
  obtain ⟨b,hb⟩ := a c
  have q : b = 0 ∨ b = 1 ∨ b = 2 ∨ b = 3 := by omega
  rcases q with rfl|rfl|rfl|rfl <;> rfl

abbrev AddressPair := Int × Fin 492

def site (c : Int) (p : Nat) : AddressPair :=
  (c,⟨(p/2)%492,Nat.mod_lt _ (by decide)⟩)

def bank (s : Store Int) : Data AddressPair :=
  fun z => (s z.1).read 256 z.2.val

def port : Pos Int Stop → Destination AddressPair Stop
  | .terminal t => .exit t
  | .inlet c p => .inlet (site c p) (p % 2 == 1)

def channel : Option Bool → Nat
  | none => 2
  | some b => if b then 1 else 0

/-- Both the address set and the wiring are fixed independently of the
    machine and its input. -/
def graph : Travellers.Wire AddressPair Stop :=
  fun z b => port (lineWire z.1 z.2.val (channel b))

def view (p : Pos Int Stop) (s : Store Int) : Logical AddressPair Stop :=
  (port p, bank s)

theorem change_one (c : Int) (p : Nat) (h : p/2 < 492) (s : Store Int) (hs : Good s) :
    Good (replace s c (changed p (s c))) ∧
    bank (replace s c (changed p (s c))) = Travellers.flip (bank s) (site c p) := by
  obtain ⟨good,read⟩ := tree_put _ _ (hs c) (p/2) (by omega) (!((s c).read 256 (p/2)))
  have e : (p/2) % 492 = p/2 := Nat.mod_eq_of_lt h
  constructor
  · intro d
    by_cases dc : d = c
    · subst d
      rw [replace_same]
      exact good
    · rw [replace_other _ _ _ _ dc]
      exact hs d
  · funext z
    obtain ⟨d,j⟩ := z
    by_cases dc : d = c
    · subst d
      have read' := read j.val (by omega)
      change (changed p (s c)).read 256 j.val =
        (if p/2 = j.val then !((s c).read 256 (p/2)) else (s c).read 256 j.val) at read'
      simp [bank,Travellers.flip,site,e,Fin.ext_iff,read']
    · simp [bank,Travellers.flip,site,dc,Ne.symm dc]

theorem local_step (c : Int) (p : Nat) (h : p/2 < 492) (s : Store Int) (hs : Good s) :
    Travellers.step graph (view (.inlet c p) s) =
      view (lineWire c (p/2) (outlet p (s c))) (replace s c (changed p (s c))) := by
  have e : (p/2) % 492 = p/2 := Nat.mod_eq_of_lt h
  simp only [view,port,Travellers.step,(change_one c p h s hs).2]
  congr 1
  simp only [graph,site,bank,e,outlet]
  cases (p % 2 == 1) <;> rfl

theorem walk_succ (g : Travellers.Wire AddressPair Stop) (x : Logical AddressPair Stop)
    (n : Nat) :
    Travellers.walk g x (n+1) = Travellers.walk g (Travellers.step g x) n := by
  induction n with
  | zero => rfl
  | succ n ih =>
    rw [Travellers.walk, ih]
    rfl

/-- Every old primitive path is simulated, including its nonterminal proper
    prefixes. In particular an invalid-exit marker cannot cause a spurious
    complete absorption on a source with arbitrarily long paths. -/
theorem paths {k p s q t}
    (path : Steps lineWire k p s q t) (active : Active p) (good : Good s) :
    Travellers.walk graph (view p s) k = view q t ∧
    ∀ m, m < k → ¬ Travellers.Halted (Travellers.walk graph (view p s) m) := by
  induction path with
  | nil => exact ⟨rfl, by intro m lt; omega⟩
  | @more n p s u v q t one _ ih =>
    cases p with
    | terminal => simp [step] at one
    | inlet c a =>
      change a/2 < 492 at active
      change some (_,_) = some (u,v) at one
      obtain ⟨rfl,rfl⟩ := Prod.mk.inj (Option.some.inj one)
      obtain ⟨eq,start⟩ := ih (wire _ _ _) (change_one _ _ active _ good).1
      have e := local_step c a active s good
      constructor
      · rw [walk_succ,e,eq]
      · intro m lt
        cases m with
        | zero => rintro ⟨_,he⟩; cases he
        | succ m =>
          rw [walk_succ,e]
          exact start _ (by omega)

/-- A physical occurrence at the fixed starting port (0,123). -/
def start (a : Tape) : Logical AddressPair Stop :=
  view (.inlet 0 123) (lineStore a)

def go (a : Tape) (d : Schedule) :=
  Travellers.run graph (Travellers.encode (start a)) d

def read (s : Travellers.State AddressPair Stop) : Tape :=
  fun c => if s.bits false (c,0) then
    if s.bits false (c,211) then 3 else 2
  else
    if s.bits false (c,211) then 1 else 0

theorem physical {k s a} (path : Steps lineWire k (.inlet 0 123)
    (lineStore a) (.terminal .halt) s) (d : Schedule) :
    Travellers.Absorbed (go a d (7*k)) ∧ read (go a d (7*k)) = lineRead s := by
  unfold go start
  have eq := (paths path (by change 123 / 2 < 492; decide) (good_start a)).1
  rw [Travellers.simulation,eq,Travellers.encode_absorbed]
  exact ⟨⟨.halt,rfl⟩,rfl⟩

theorem persistent (a : Tape) (d : Schedule) (k m : Nat)
    (h : Travellers.Absorbed (go a d k)) : go a d (k+m) = go a d k := by
  unfold go at *
  rw [Travellers.run_add,Travellers.stable graph h]

theorem unique (a : Tape) (d : Schedule) (k m : Nat)
    (h : Travellers.Absorbed (go a d k)) (g : Travellers.Absorbed (go a d m)) :
    go a d k = go a d m := by
  rw [← persistent a d k m h,Nat.add_comm k m,persistent a d m k g]

variable {n : Nat} (M : Cocke.Machine n) {t : Cocke.Ordinary.Config n} {r : Nat}

def load (t : Cocke.Ordinary.Config n) (r : Nat) : Tape :=
  (Seven.loadMachine M t r).config.tape

theorem raw (d : Schedule) (b : Cocke.Ordinary.Bounded t r) :
    Seven.stops M t ↔ ∃ k, Travellers.Absorbed (go (load M t r) d k) := by
  obtain ⟨first,halt,_,forever⟩ := Seven.universal M b
  constructor
  · intro h
    obtain ⟨y,k,s,path,_⟩ := halt.mp h
    rw [first] at path
    exact ⟨_,(physical path d).1⟩
  · intro h
    obtain ⟨k,hk⟩ := (Travellers.absorption_iff graph (start (load M t r)) d).mp h
    apply Classical.byContradiction
    intro live
    obtain ⟨q,s,path⟩ := forever.mp live (k+1)
    exact (paths path (by change 123 / 2 < 492; decide)
      (good_start _)).2 k (by omega) hk

theorem outputs (d : Schedule) (b : Cocke.Ordinary.Bounded t r) (f : Cocke.Config n) :
    Seven.result M t f ↔ ∃ k, Travellers.Absorbed (go (load M t r) d k) ∧
      Seven.Decodes (read (go (load M t r) d k)) (Seven.report f) := by
  obtain ⟨first,halt,answer,_⟩ := Seven.universal M b
  constructor
  · intro h
    obtain ⟨y,⟨k,s,path,eq⟩,out⟩ := (answer f).mp h
    rw [first] at path
    obtain ⟨done,readout⟩ := physical path d
    refine ⟨_,done,?_⟩
    rw [← eq,← readout] at out
    exact out
  · rintro ⟨k,done,out⟩
    have stops := (raw M d b).mpr ⟨k,done⟩
    obtain ⟨y,hit⟩ := halt.mp stops
    refine (answer f).mpr ⟨y,hit,?_⟩
    obtain ⟨m,s,path,eq⟩ := hit
    rw [first] at path
    obtain ⟨done',readout⟩ := physical path d
    rw [unique _ _ _ _ done done'] at out
    rw [← eq,← readout]
    exact out

theorem universal (d : Schedule) (b : Cocke.Ordinary.Bounded t r) :
    let y := go (load M t r) d
    (Seven.stops M t ↔ ∃ k, Travellers.Absorbed (y k)) ∧
    (∀ f, Seven.result M t f ↔ ∃ k, Travellers.Absorbed (y k) ∧
      Seven.Decodes (read (y k)) (Seven.report f)) ∧
    (¬Seven.stops M t ↔ ∀ k, Travellers.Enabled graph (y k)) := by
  refine ⟨raw M d b,outputs M d b,?_⟩
  constructor
  · intro live k
    exact (Travellers.no_deadlock graph (start (load M t r)) d k).resolve_left
      (fun h => live ((raw M d b).mpr ⟨k,h⟩))
  · intro progress stops
    obtain ⟨k,h⟩ := (raw M d b).mp stops
    have enabled := progress k
    obtain ⟨t,u,ht,hu⟩ := h
    unfold Travellers.Enabled Travellers.solo at enabled
    simp [ht,hu,Travellers.move] at enabled

#print axioms universal
end Traveller492
