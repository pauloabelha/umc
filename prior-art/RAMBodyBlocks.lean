import RAMRegions

/-! These local progress theorems run on an actual CPU configuration
and retain the outside state exactly. They may be composed while an
outer caller marker remains armed. Their hypotheses are actual local
ready slices and checked static regions, not a proposed full receipt. -/
set_option maxRecDepth 30000
set_option maxHeartbeats 2000000
namespace MarbleCore.RAMBodyBlocks
open PriorArt Certificate FullImportCheck RippleMeter
open MarbleCore.Marbly8Checked MarbleCore.Marbly8RAMProjection RAMRegions

structure Effect (c : Circuit) (base width : Nat) (g : Config)
    (destination : Position) (final : List Nat) (ss ls : Nat) (g' : Config) : Prop where
  metered : meter c (ss+ls) g=some ⟨g',ss,ls⟩
  position : g'.pos=destination
  readySlice : (g'.state.drop base).take width=final
  frame : ∀ j, j<base ∨ base+width≤j → g'.state[j]?=g.state[j]?
  visits : RegionEmbedding.Visits c g (ss+ls) (fun k => base≤k ∧ k<base+width)

theorem apply_block {c global : Circuit} {base : Nat} {out : Nat → Position}
    {g s f : Config} {ss ls : Nat}
    (wire : CheckedRegion.check c global base out=true)
    (entry : g.pos=CheckedRegion.shifted base out s.pos)
    (len : s.state.length=c.sites.length)
    (flen : f.state.length=c.sites.length)
    (start : (g.state.drop base).take c.sites.length=s.state)
    (proof : meter c (ss+ls) s=some ⟨f,ss,ls⟩) :
    ∃ g', Effect global base c.sites.length g
      (CheckedRegion.shifted base out f.pos) f.state ss ls g' := by
  obtain ⟨g',m,p,points,frame⟩ := CheckedRegion.run wire entry len start proof
  exact ⟨g',m,p,CheckedRegion.slice_from_points flen points,frame,CheckedRegion.run_visits wire entry len start proof⟩

theorem preserves_disjoint {c : Circuit} {base width : Nat} {g : Config}
    {dst : Position} {final : List Nat} {ss ls : Nat} {g' : Config}
    (h : Effect c base width g dst final ss ls g') (other w : Nat)
    (disjoint : other+w≤base ∨ base+width≤other) :
    (g'.state.drop other).take w=(g.state.drop other).take w :=
  CheckedRegion.slice_frame h.frame disjoint

theorem cell_meter (b : Bool) (op : RegisterCell.Operation) :
    meter RegisterCell.circuit (RegisterCell.perKind b op+RegisterCell.perKind b op)
      (RegisterCell.beginState b op) =
    some ⟨RegisterCell.finishState b op,RegisterCell.perKind b op,RegisterCell.perKind b op⟩ := by
  cases b <;> cases op <;> decide

theorem ram_cell {d : Compact} {l : Layout} {q : Projection} {groups : Array Group}
    (h : allRegions d l q groups=true) (r : Nat) (hr : r<488) (old : Bool)
    (op : RegisterCell.Operation) (g : Config)
    (entry : g.pos=CheckedRegion.shifted (l.ramBase+16*r) (ramExit l q r) (RegisterCell.entry op))
    (ready : (g.state.drop (l.ramBase+16*r)).take 16=RegisterCell.readyState old) :
    ∃ g', Effect (decode d) (l.ramBase+16*r) 16 g
      (ramExit l q r (RegisterCell.exitPort old op)) (RegisterCell.readyState (RegisterCell.newBit old op))
      (RegisterCell.perKind old op) (RegisterCell.perKind old op) g' := by
  have cs : RegisterCell.circuit.sites.length=16 := RegisterCell.circuit_size
  have hlen : (RegisterCell.beginState old op).state.length=RegisterCell.circuit.sites.length := by
    cases old <;> cases op <;> decide
  have flen : (RegisterCell.finishState old op).state.length=RegisterCell.circuit.sites.length := by
    cases old <;> cases op <;> decide
  have hstart : (g.state.drop (l.ramBase+16*r)).take RegisterCell.circuit.sites.length=
    (RegisterCell.beginState old op).state := by rw [cs]; exact ready
  obtain ⟨g',z⟩ := apply_block (ram_cells_sound h r hr) entry hlen flen hstart (cell_meter old op)
  exact ⟨g',by simpa [cs,RegisterCell.finishState,CheckedRegion.shifted] using z⟩

theorem flag_meter (a b : Bool) (op : RegisterFlagLogic.Op) :
    meter RegisterFlagLogic.circuit (RegisterFlagLogic.perKind a b op+RegisterFlagLogic.perKind a b op)
      (RegisterFlagLogic.beginState a b op) =
    some ⟨RegisterFlagLogic.finishState a b op,RegisterFlagLogic.perKind a b op,RegisterFlagLogic.perKind a b op⟩ := by
  obtain ⟨_,es,rr,len,hs,hl,_⟩ := RegisterFlagLogic.honesty a b op
  rw [RegisterFlagLogic.flatten_exact] at rr
  have z := RegisterALUWord.meter_replay rr
  rw [len,hs,hl] at z
  simpa [RegisterFlagLogic.visits,Nat.two_mul] using z

theorem flag_digit {d : Compact} {l : Layout} {q : Projection} {groups : Array Group}
    (h : allRegions d l q groups=true) (i : Nat) (hi : i<8) (a b : Bool)
    (op : RegisterFlagLogic.Op) (g : Config)
    (entry : g.pos=CheckedRegion.shifted (364*(7-i)) (flagExit d (7-i)) (RegisterFlagLogic.entry op))
    (ready : (g.state.drop (364*(7-i))).take 364=RegisterFlagLogic.pairReady a b) :
    ∃ g', Effect (decode d) (364*(7-i)) 364 g
      (CheckedRegion.shifted (364*(7-i)) (flagExit d (7-i)) (RegisterFlagLogic.finishState a b op).pos)
      (RegisterFlagLogic.finishState a b op).state
      (RegisterFlagLogic.perKind a b op) (RegisterFlagLogic.perKind a b op) g' := by
  have cs : RegisterFlagLogic.circuit.sites.length=364 := RegisterFlagLogic.circuit_size
  have hlen : (RegisterFlagLogic.beginState a b op).state.length=RegisterFlagLogic.circuit.sites.length := by
    rw [cs]; exact RegisterFlagLogic.pairReady_size a b
  have flen : (RegisterFlagLogic.finishState a b op).state.length=RegisterFlagLogic.circuit.sites.length := by
    rw [cs]; cases a <;> cases b <;> cases op <;> decide
  have hstart : (g.state.drop (364*(7-i))).take RegisterFlagLogic.circuit.sites.length=
    (RegisterFlagLogic.beginState a b op).state := by rw [cs]; exact ready
  obtain ⟨g',z⟩ := apply_block (flag_sound h i hi) entry hlen flen hstart (flag_meter a b op)
  exact ⟨g',by simpa [cs] using z⟩

#print axioms apply_block
#print axioms preserves_disjoint
#print axioms ram_cell
#print axioms flag_digit
end MarbleCore.RAMBodyBlocks
