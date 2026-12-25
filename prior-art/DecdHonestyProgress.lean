import DecdCanonical
import Marbly8UniformBase

namespace MarbleCore.DecdHonestyProgress
open PriorArt Certificate Common RippleMeter FullImportCheck
open Marbly8Checked Marbly8Uniform DecdCanonical Marbly8Decd

theorem decd_honesty_progress {d : Compact} {l : Layout} {p : Path}
    (h : canonicalPathCheck d l p=true) (isolate : dIsolationCheck l=true)
    (entries : d.entries.size=16)
    {rom : Array Word} {s : State} (legal : Legal rom s p.fetch.pc)
    (op : rom[p.fetch.pc]!.op=5) :
    HonestyProgress d l rom s p.fetch.pc := by
  have pc := legal.2.2.1
  have nf := legal.2.2.2.2.1
  have z := canonical_isa_decd h isolate entries rom s pc op
  have sr : isaPosition d s=architecturalPosition d s := by
    simp [isaPosition,architecturalPosition,outcome,pc,nf,Marbly8JMP.pcPosition]
  have tr : isaPosition d (step rom[p.fetch.pc]! s)=architecturalPosition d (step rom[p.fetch.pc]! s) := by
    unfold step
    rw [op]
    split <;> simp [isaPosition,architecturalPosition,outcome,nf,pc,Marbly8JMP.pcPosition]
  dsimp only at z
  rw [sr,tr] at z
  exact ⟨_,_,_,z.1,z.2⟩

#print axioms decd_honesty_progress
end MarbleCore.DecdHonestyProgress
