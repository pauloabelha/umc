import LoadWordBody

namespace MarbleCore.StoreWordBody
open PriorArt Certificate FullImportCheck RippleMeter
open MarbleCore.Marbly8Checked MarbleCore.Marbly8RAMProjection RAMRegions RAMDecoderBody CallerBody WordReady
open SerialRAMGenerator

def cursor (l : Layout) (q : Projection) (i : Nat) : Position :=
  if i<8 then actualPos l q (SerialRAMGenerator.call (ext shape i) .read) else actualPos l q (.exit 1)

theorem after_cursor (l : Layout) (q : Projection) (i : Nat) :
    actualPos l q (storeAfter shape i)=cursor l q (i+1) := by
  by_cases h : i+1<8 <;> simp [storeAfter,cursor,shape,h]

def patch (a i : Nat) (b : Operand) (bits : List Bool) : Nat → List Bool
  | 0 => bits
  | n+1 => patch a (i+1) b (bits.set (mem shape a i) (b i)) n

theorem store_tail {d : Compact} {l : Layout} {q : Projection} {groups : Array Group}
    (all : allRegions d l q groups=true) (rl : BReadCall.linkCheck d groups=true)
    (sl : StoreBitBody.linkCheck l q groups=true) (sep : separateCheck l groups=true)
    {a : Nat} (ha : a<16)
    (n i : Nat) (remaining : i+n=8) (u b : Operand) (bits : List Bool) (g : Config)
    (addr : AddressReady shape a bits) (entry : g.pos=cursor l q i)
    (ready : RamReady l bits g) (digits : Digits u b g)
    (reads : ReadMarkers groups g) (writes : WriteMarkers groups g) :
    ∃ half y, meter (decode d) (half+half) g=some ⟨y,half,half⟩ ∧
      y.pos=cursor l q 8 ∧ Digits u b y ∧ ReadMarkers groups y ∧ WriteMarkers groups y ∧
      RamReady l (patch a i b bits n) y ∧ AddressReady shape a (patch a i b bits n) ∧
      (∀ k, k<l.ramBase+16*mem shape a i ∨ l.ramBase+16*mem shape a (i+n)≤k →
        y.state[k]?=g.state[k]?) ∧
      RegionEmbedding.Visits (decode d) g (half+half) SafeSite := by
  induction n generalizing i bits g with
  | zero =>
    have eq : i=8 := by omega
    subst i
    exact ⟨0,g,rfl,entry,digits,reads,writes,ready,addr,fun _ _ => rfl,by intro j hj; omega⟩
  | succ n ih =>
    have hi : i<8 := by omega
    have ent : g.pos=actualPos l q (SerialRAMGenerator.call (ext shape i) .read) := by simpa [cursor,hi] using entry
    let r:=mem shape a i
    let m:=BReadCall.group groups i
    let h:=BReadCall.costHalf m 0+24+RegisterCell.perKind bits[r]! (writeValue (b i).toNat)
    obtain ⟨x,meter1,pos,readyX,frame,visit1⟩ :=
      StoreBitBody.store_bit all rl sl addr ready ha hi (u i) (b i) ent (digits i hi) (reads i hi 0 (by decide)) (reads i hi 1 (by decide))
    have hr : r<488 := (mem_bounds shape a i ha hi).2
    obtain ⟨digitsX,readsX,writesX⟩:=store_ready_step sep digits reads writes r hr frame
    have addrX : AddressReady shape a (bits.set r (b i)) :=
      address_frame addr (mem_bounds shape a i ha hi).1 (b i)
    obtain ⟨tail,y,meter2,finish,dy,ry,wy,readyY,addrY,fy,visit2⟩ :=
      ih (i+1) (by omega) (bits.set r (b i)) x addrX (pos.trans (after_cursor l q i))
        readyX digitsX readsX writesX
    refine ⟨h+tail,y,?_,finish,dy,ry,wy,readyY,addrY,?_,?_⟩
    · have m1 : meter (decode d) (h+h) g=some ⟨x,h,h⟩ := meter1
      have z:=meter_append _ _ _ _ _ _ m1 meter2
      have eq : h+h+(tail+tail)=(h+tail)+(h+tail) := by omega
      rwa [eq] at z
    · intro k out
      have o1 : k<l.ramBase+16*r ∨ l.ramBase+16*r+16≤k := by
        change k<l.ramBase+16*mem shape a i ∨ l.ramBase+16*mem shape a (i+n+1)≤k at out
        unfold r mem at *
        omega
      have o2 : k<l.ramBase+16*mem shape a (i+1) ∨ l.ramBase+16*mem shape a (i+1+n)≤k := by
        unfold mem at *; omega
      exact (fy k o2).trans (frame k o1)
    · have m1 : meter (decode d) (h+h) g=some ⟨x,h,h⟩ := meter1
      have vv : RegionEmbedding.Visits (decode d) g (h+h) SafeSite := visit1
      have zz:=RegionEmbedding.visits_append m1 vv visit2
      have eq : h+h+(tail+tail)=(h+tail)+(h+tail) := by omega
      rwa [eq] at zz

theorem store_word {d : Compact} {l : Layout} {q : Projection} {groups : Array Group}
    (all : allRegions d l q groups=true) (rl : BReadCall.linkCheck d groups=true)
    (sl : StoreBitBody.linkCheck l q groups=true) (sep : separateCheck l groups=true)
    {a : Nat} (ha : a<16) (u b : Operand) (bits : List Bool) (g : Config)
    (addr : AddressReady shape a bits) (entry : g.pos=actualPos l q (storeEntry shape))
    (ready : RamReady l bits g) (digits : Digits u b g)
    (reads : ReadMarkers groups g) (writes : WriteMarkers groups g) :
    ∃ half y, meter (decode d) (half+half) g=some ⟨y,half,half⟩ ∧
      y.pos=actualPos l q (.exit 1) ∧ Digits u b y ∧ ReadMarkers groups y ∧ WriteMarkers groups y ∧
      RamReady l (patch a 0 b bits 8) y ∧ AddressReady shape a (patch a 0 b bits 8) ∧
      (∀ k, k<l.ramBase+16*mem shape a 0 ∨ l.ramBase+16*mem shape a 8≤k → y.state[k]?=g.state[k]?) ∧
      RegionEmbedding.Visits (decode d) g (half+half) SafeSite := by
  have ent : g.pos=cursor l q 0 := entry
  obtain ⟨half,y,m,p,dy,ry,wy,ram,ad,f,visit⟩ := store_tail all rl sl sep ha 8 0 (by decide) u b bits g addr ent ready digits reads writes
  exact ⟨half,y,m,p,dy,ry,wy,ram,ad,f,visit⟩

#print axioms store_tail
#print axioms store_word
end MarbleCore.StoreWordBody
