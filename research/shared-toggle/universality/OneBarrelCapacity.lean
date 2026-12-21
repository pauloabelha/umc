import OneBarrelNetwork

/-!
# What a finite strip can do

The required interval may depend on the prefix. The same interval
works for every schedule. A boundary event has its own terminal port
and cannot be followed by any visit, even under a different schedule.
-/

open FixedNeighbor FixedNeighbor.SignedReplay
namespace MarbleRelay.OneBarrel

variable {D : Type} {v : Device D} {n : Nat} {a : Start} {f : Config}

/-- Choose enough cells to cover the inscription and the first n moves
    of the seven-state table. Enlarging this strip preserves the entire
    decoded tape, the head and control at the next instruction. -/
theorem capacity (ok : Works v) (moves : SourceRun n a.config f) :
    ∃ low high, low ≤ a.lo ∧ a.hi ≤ high ∧
      ∀ lo hi, lo ≤ low → high ≤ hi →
      ∀ d : Nat → Delay (Address lo hi) D,
      ∃ p : Prefix lo hi n a.config f, ∃ k, n ≤ k ∧ k ≤ 1500*n ∧
      ∃ z, run v (signedWire lo hi) d k (ready (actualInlet a.config p.start)
        (initStore (load a.image))) = some z ∧
        z.pos = actualInlet f p.finish ∧ readTape z.bits = f.tape := by
  obtain ⟨l,h,hl,hr,_,small,_⟩ :=
    finite_prefix_with_inscription moves a.image rfl a.support
  refine ⟨l,h,hl,hr,?_⟩
  intro lo hi left right d
  obtain ⟨p,k,lower,upper,t,path,banks⟩ :=
    prefix_in_any_wider_array small left right a.image rfl
  have tape := readTape_after_prefix p a.image rfl a.support (Int.le_trans left hl)
    (Int.le_trans hr right) t banks
  have reach := (project ok (signedWire lo hi) d k
    (ready (actualInlet a.config p.start) (initStore (load a.image))) _ _).mpr path
  obtain ⟨z,walk,eq⟩ := Option.map_eq_some_iff.mp reach
  obtain ⟨atHead,stored⟩ := Prod.mk.inj eq
  exact ⟨p,k,lower,upper,z,walk,atHead,(congrArg readTape stored).trans tape⟩

/-- The same proof covers a genuine halt, left exhaustion and right
    exhaustion, with exactly the indicated terminal and final write. -/
theorem terminal {lo hi : Int} {stop : Stop} (ok : Works v)
    (p : Prefix lo hi n a.config f) (endAt : TerminalSpec lo hi f stop)
    (d : Nat → Delay (Address lo hi) D) :
    ∃ k, n+1 ≤ k ∧ k ≤ 1500*(n+1) ∧
    ∃ z, run v (signedWire lo hi) d k (ready (actualInlet a.config p.start)
      (initStore (load a.image))) = some z ∧ z.pos = .terminal stop ∧
      bankMatches (write f) z.bits ∧ ∀ d', pass v (signedWire lo hi) z d' = none := by
  obtain ⟨k,lower,upper,t,path,banks⟩ :=
    replay_to_terminal p (initStore (load a.image)) (initialized _) endAt
  have reach := (project ok (signedWire lo hi) d k
    (ready (actualInlet a.config p.start) (initStore (load a.image))) _ _).mpr path
  obtain ⟨z,walk,eq⟩ := Option.map_eq_some_iff.mp reach
  obtain ⟨last,stored⟩ := Prod.mk.inj eq
  refine ⟨k,lower,upper,z,walk,last,stored.symm ▸ banks,?_⟩
  intro d'
  rw [pass,last]

/-- Specialize the other compiler so its entire dependency tree can be
    checked separately from the seven-state graph. -/
theorem pair_direct (M : Cocke.Machine n) (d : Nat → Delay (Direct.Cell (2*n)) Order)
    (c f : Cocke.Ordinary.Config n) :
    (∃ j, Cocke.Ordinary.Run M j c f ∧ M f.state (f.tape f.head) = none) ↔
      ∃ k z, run pair (Direct.board M) d k (ready (Direct.inlet c) (Direct.memory c.tape)) =
        some z ∧ z.pos = Direct.sink f ∧ Direct.inspect z.bits = f.tape :=
  direct M pair_works d c f

#print axioms pair_direct
#print axioms capacity
#print axioms terminal
end MarbleRelay.OneBarrel
