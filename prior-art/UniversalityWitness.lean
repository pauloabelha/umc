import OneBarrelNetwork

/-! Concrete non-vacuity of the direct universality refinement: one
program really writes, advances, and halts; another cannot halt. We use
the exact abstract one-barrel implementation and quantify over its
admissible schedules rather than assume a working arbitrary Device. -/
namespace UMC.UniversalityWitness
open Cocke.Ordinary
open MarbleRelay MarbleRelay.OneBarrel
open FixedNeighbor

def blank : Cocke.Ordinary.Config 2 := ⟨0,0,fun _ => false⟩

def action : Cocke.Action 2 := ⟨true,false,1⟩

def writeAndHalt : Cocke.Machine 2 := fun q _ =>
  if q=0 then some action else none

def written : Cocke.Ordinary.Config 2 := step blank action

theorem bounded_blank : Bounded blank 0 := by
  intro j _
  rfl

theorem bounded_written : Bounded written 1 := by
  intro j h
  have hn : j≠0 := by
    change j < 1-(1:Int) ∨ 1+(1:Int)<j at h
    omega
  simp [written,Cocke.Ordinary.step,blank,hn]

theorem source_writes : Run writeAndHalt 1 blank written ∧
    writeAndHalt written.state (written.tape written.head)=none ∧
    written.tape 0=true ∧ written.head=1 := by
  exact ⟨.more (a:=action) rfl (.nil _),rfl,rfl,rfl⟩

theorem native_writes (d : Nat → Delay (Direct.Cell (2*2)) Order) :
    ∃ k z,
      run pair (Direct.board writeAndHalt) d k
        (ready (Direct.inlet blank) (Direct.memory blank.tape))=some z ∧
      z.pos=Direct.sink written ∧ Direct.inspect z.bits 0=true := by
  obtain ⟨k,z,path,exit,mem⟩ := (direct writeAndHalt pair_works d blank written).mp
    ⟨1,source_writes.1,source_writes.2.1⟩
  exact ⟨k,z,path,exit,congrFun mem 0⟩

def neverHalts : Cocke.Machine 2 := fun _ _ => some action

theorem native_never_stuck (d : Nat → Delay (Direct.Cell (2*2)) Order) :
    ∀ k, ∃ z, run pair (Direct.board neverHalts) d k
      (ready (Direct.inlet blank) (Direct.memory blank.tape))=some z := by
  apply (direct_divergence neverHalts pair_works d blank).mp
  rintro ⟨j,z,_,h⟩
  cases h

/-- The admissible schedule type is inhabited; here every local ordering
is false and inactive helpers advance two stages between visits. -/
def concreteSchedule (_ : Nat) : Delay (Direct.Cell (2*2)) Order :=
  ⟨fun _ => false,fun _ _ => 2⟩

theorem concrete_write_run :
    ∃ k z, run pair (Direct.board writeAndHalt) concreteSchedule k
      (ready (Direct.inlet blank) (Direct.memory blank.tape))=some z ∧
      z.pos=Direct.sink written ∧ Direct.inspect z.bits 0=true :=
  native_writes concreteSchedule

#print axioms bounded_blank
#print axioms bounded_written
#print axioms source_writes
#print axioms native_writes
#print axioms native_never_stuck
#print axioms concrete_write_run
end UMC.UniversalityWitness
