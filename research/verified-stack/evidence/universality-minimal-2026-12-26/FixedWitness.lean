import OneBarrelFixed
import UniversalityWitness

/-! A concrete nonempty initial inscription and actual output, under every
    admitted schedule of the fixed interpreter's barrel network. -/
namespace UMC.FixedWitness
open Cocke.Ordinary
open FixedNeighbor FixedNeighbor.SignedReplay
open MarbleRelay.OneBarrel
open UMC.UniversalityWitness

theorem fixed_writes (d : Nat → Delay Int MarbleRelay.Order) :
    ∃ k z, run pair lineWire d k
      (ready (.inlet 0 13) (lineStore (Seven.loadMachine writeAndHalt blank 0).config.tape)) =
      some z ∧ z.pos = .terminal .halt ∧
      Seven.Decodes (lineRead z.bits) (Seven.report (encode written 1)) := by
  have result : Seven.result writeAndHalt blank (encode written 1) :=
    ⟨1, written, source_writes.1, source_writes.2.1, matches_encode bounded_written⟩
  have correct := universal writeAndHalt d bounded_blank
  obtain ⟨y, ⟨k,z,walk,exit,tape⟩,decoded⟩ := (correct.2.1 _).mp result
  exact ⟨k,z,walk,exit,tape ▸ decoded⟩

#print axioms fixed_writes
end UMC.FixedWitness
