import BReadCall

namespace MarbleCore.RAMDecoderBody
open PriorArt Certificate Common FullImportCheck RippleMeter
open MarbleCore.Marbly8Checked MarbleCore.Marbly8RAMProjection RAMRegions RAMBodyBlocks
open SerialRAMGenerator
open RegisterCell

/-- A read restores its local slice and outside frame, hence entire
retained state is unchanged, including active caller markers. -/
theorem restored_state {c : Circuit} {base width : Nat} {g g' : Config}
    {dst : Position} {final : List Nat} {ss ls : Nat}
    (h : Effect c base width g dst final ss ls g')
    (initial : (g.state.drop base).take width=final) : g'.state=g.state := by
  apply List.ext_getElem?
  intro j
  by_cases inside : base≤j ∧ j<base+width
  · let i:=j-base
    have il : i<width := by unfold i; omega
    have eq : base+i=j := by unfold i; omega
    have same := h.readySlice.trans initial.symm
    have z := congrArg (fun x : List Nat => x[i]?) same
    simpa [il,List.getElem?_drop,eq] using z
  · exact h.frame j (by omega)

def RamReady (l : Layout) (bits : List Bool) (g : Config) : Prop :=
  ∀ r, r<488 → (g.state.drop (l.ramBase+16*r)).take 16=RegisterCell.readyState bits[r]!

def actualPos (l : Layout) (q : Projection) (p : Position) : Position :=
  rawPosition (project l q p)

theorem raw_odd (n : Nat) : rawPosition (Int.ofNat (2*n+1))=.inlet n 1 := by
  rw [rawPosition,if_pos (show (0:Int)≤Int.ofNat (2*n+1) from Int.natCast_nonneg _)]
  change Position.inlet ((2*n+1)/2) ((2*n+1)%2)=.inlet n 1
  congr <;> omega

theorem call_position (l : Layout) (q : Projection) (r : Nat) (hr : r<488)
    (op : RegisterCell.Operation) :
    actualPos l q (SerialRAMGenerator.call r op) =
      CheckedRegion.shifted (l.ramBase+16*r) (ramExit l q r) (RegisterCell.entry op) := by
  cases op
  · change actualPos l q (.inlet (16*r+1) 1)=.inlet (l.ramBase+16*r+1) 1
    simp only [actualPos,project,if_pos (show 16*r+1<7808 by omega)]
    simpa only [Nat.add_assoc] using raw_odd (l.ramBase+16*r+1)
  · change actualPos l q (.inlet (16*r+9) 1)=.inlet (l.ramBase+16*r+9) 1
    simp only [actualPos,project,if_pos (show 16*r+9<7808 by omega)]
    simpa only [Nat.add_assoc] using raw_odd (l.ramBase+16*r+9)
  · change actualPos l q (.inlet (16*r+13) 1)=.inlet (l.ramBase+16*r+13) 1
    simp only [actualPos,project,if_pos (show 16*r+13<7808 by omega)]
    simpa only [Nat.add_assoc] using raw_odd (l.ramBase+16*r+13)

theorem read_cell {d : Compact} {l : Layout} {q : Projection} {groups : Array Group}
    (all : allRegions d l q groups=true) {bits : List Bool} {g : Config}
    (ready : RamReady l bits g) (r : Nat) (hr : r<488)
    (entry : g.pos=actualPos l q (SerialRAMGenerator.call r .read)) :
    ∃ y, meter (decode d) 12 g=some ⟨y,6,6⟩ ∧
      y.pos=actualPos l q (SerialRAMGenerator.continuation shape r bits[r]!.toNat) ∧
      y.state=g.state ∧ RegionEmbedding.Visits (decode d) g 12 SafeSite := by
  rw [call_position l q r hr .read] at entry
  obtain ⟨y,ef⟩ := ram_cell all r hr bits[r]! .read g entry (ready r hr)
  have count : RegisterCell.perKind bits[r]! .read=6 := rfl
  have o : RegisterCell.exitPort bits[r]! .read=bits[r]!.toNat := rfl
  have nv : RegisterCell.newBit bits[r]! .read=bits[r]! := rfl
  have ef' : Effect (decode d) (l.ramBase+16*r) 16 g
      (actualPos l q (SerialRAMGenerator.continuation shape r bits[r]!.toNat))
      (RegisterCell.readyState bits[r]!) 6 6 y := by simpa [count,o,nv,actualPos,ramExit] using ef
  exact ⟨y,ef'.metered,ef'.position,restored_state ef' (ready r hr),
    RegionEmbedding.visits_mono ef'.visits (fun k hk => ram_area (area_sound all) r k hr hk)⟩

theorem decoder_walk {d : Compact} {l : Layout} {q : Projection} {groups : Array Group}
    (all : allRegions d l q groups=true) {a ctx depth pref n : Nat} {bits : List Bool} {g : Config}
    (addr : AddressReady shape a bits) (ready : RamReady l bits g)
    (hc : ctx<contexts shape) (length : depth+n=shape.k) (positive : n>0) (hp : pref<2^depth)
    (entry : g.pos=actualPos l q (SerialRAMGenerator.call (node shape ctx (heap depth pref)) .read)) :
    ∃ y, meter (decode d) (12*n) g=some ⟨y,6*n,6*n⟩ ∧
      y.pos=actualPos l q (contextDestination shape ctx (foldRemaining a n pref)) ∧
      y.state=g.state ∧ RegionEmbedding.Visits (decode d) g (12*n) SafeSite := by
  induction n generalizing depth pref g with
  | zero => omega
  | succ n ih =>
    have hd : depth<shape.k := by omega
    let r:=node shape ctx (heap depth pref)
    have rb0 := node_bound shape ctx _ hc (heap_internal hd hp)
    have rb : r<488 := by
      have eq : addrCells shape=360 := by decide
      change r<addrCells shape at rb0
      omega
    obtain ⟨z,m,pos,state,visit⟩ := read_cell all ready r rb entry
    have lookup := addr.2 ctx depth pref hc hd hp
    have old : bits[r]! = bitAt a (shape.k-1-depth) := by
      change bits[r]?=some (bitAt a (shape.k-1-depth)) at lookup
      rw [List.getElem!_eq_getElem?_getD,lookup]
      rfl 
    have ind : shape.k-1-depth=n := by omega
    rw [ind] at old
    let b := (bitAt a n).toNat
    have hb : b<2 := by unfold b; cases bitAt a n <;> decide
    rw [old] at pos
    have childBound := prefix_child_bound hp hb
    cases n with
    | zero =>
      rw [decoder_finish shape ctx depth pref b hc (by omega) hp hb] at pos
      exact ⟨z,by simpa using m,pos,state,by simpa using visit⟩
    | succ n =>
      rw [decoder_step shape ctx depth pref b hc (by omega) hp hb] at pos
      have readyZ : RamReady l bits z := by unfold RamReady; rw [state]; exact ready
      obtain ⟨y,tail,finish,ustate,vTail⟩ := ih readyZ (depth:=depth+1) (pref:=2*pref+b)
        (g:=z) (by omega) (by omega) childBound pos
      have run := meter_append _ _ _ _ _ _ m tail
      have count : 12+12*(n+1)=12*(n+1+1) := by omega
      rw [count] at run
      have half : 6+6*(n+1)=6*(n+1+1) := by omega
      have visits:=RegionEmbedding.visits_append m visit vTail
      rw [count] at visits
      exact ⟨y,by simpa [half] using run,finish,ustate.trans state,visits⟩

#print axioms read_cell
#print axioms decoder_walk
end MarbleCore.RAMDecoderBody

namespace MarbleCore.RAMDecoderBody
open PriorArt Certificate FullImportCheck RippleMeter
open MarbleCore.Marbly8Checked MarbleCore.Marbly8RAMProjection RAMRegions
open SerialRAMGenerator

theorem decoder_general_cpu {d : Compact} {l : Layout} {q : Projection} {groups : Array Group}
    (all : allRegions d l q groups=true) {a ctx : Nat} {bits : List Bool} {g : Config}
    (addr : AddressReady shape a bits) (ready : RamReady l bits g)
    (ha : a<words shape) (hc : ctx<contexts shape)
    (entry : g.pos=actualPos l q (decoderEntry shape ctx)) :
    ∃ y, meter (decode d) 48 g=some ⟨y,24,24⟩ ∧
      y.pos=actualPos l q (contextDestination shape ctx a) ∧ y.state=g.state ∧
        RegionEmbedding.Visits (decode d) g 48 SafeSite := by
  have start : g.pos=actualPos l q (SerialRAMGenerator.call (node shape ctx (heap 0 0)) .read) := by
    simpa [decoderEntry,shape,nodes,words,heap] using entry
  obtain ⟨y,m,pos,state,visit⟩ := decoder_walk all addr ready hc (depth:=0) (pref:=0) (n:=4)
    (by decide) (by decide) (by decide) start
  have fc : foldRemaining a 4 0=a := by
    have h : a<2^4 := ha
    rw [fold_correct,Nat.mul_zero,Nat.zero_add,Nat.mod_eq_of_lt h]
  rw [fc] at pos
  exact ⟨y,m,pos,state,visit⟩

#print axioms decoder_general_cpu
end MarbleCore.RAMDecoderBody
