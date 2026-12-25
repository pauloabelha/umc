import WordReady

namespace MarbleCore.LoadWordBody
open PriorArt Certificate FullImportCheck RippleMeter
open MarbleCore.Marbly8Checked MarbleCore.Marbly8RAMProjection RAMRegions RAMDecoderBody CallerBody WordReady
open SerialRAMGenerator

def cursor (l : Layout) (q : Projection) (i : Nat) : Position :=
  if i<8 then actualPos l q (decoderEntry shape i) else actualPos l q (.exit 0)

theorem after_cursor (l : Layout) (q : Projection) (i : Nat) :
    actualPos l q (loadAfter shape i)=cursor l q (i+1) := by
  by_cases h : i+1<8 <;> simp [loadAfter,cursor,shape,h]

def outside (groups : Array Group) (k : Nat) : Prop :=
  (∀ i, i<8 → (k<BWriteCall.digitBase i ∨ BWriteCall.digitBase i+364≤k)) ∧
  (∀ i, i<8 → ∀ v : Bool, let m:=BWriteCall.group groups i v
    k<oneBase m ∨ oneBase m+4*m.callers.size≤k)

def source (bits : List Bool) (a i : Nat) : Bool := bits[mem shape a i]!

/-- All suffix digits execute in order through the exact CPU wire graph.
No restarted control token: the actual B writer continuation of each
digit is the next decoder entry, or the actual outer LOAD-return inlet.
The cost is the sum of literal per-digit half counts. -/
theorem load_tail {d : Compact} {l : Layout} {q : Projection} {groups : Array Group}
    (all : allRegions d l q groups=true) (wl : BWriteCall.linkCheck d groups=true)
    (ll : LoadBitBody.linkCheck d l q groups=true) (sep : separateCheck l groups=true)
    {a : Nat} {bits : List Bool} (ha : a<16) (addr : AddressReady shape a bits)
    (n i : Nat) (remaining : i+n=8) (u b : Operand) (g : Config)
    (entry : g.pos=cursor l q i) (ready : RamReady l bits g)
    (digits : Digits u b g) (markers : WriteMarkers groups g) :
    ∃ half y, meter (decode d) (half+half) g=some ⟨y,half,half⟩ ∧
      y.pos=cursor l q 8 ∧
      Digits u (fun j => if i≤j then source bits a j else b j) y ∧
      WriteMarkers groups y ∧ RamReady l bits y ∧
      (∀ k, outside groups k → y.state[k]?=g.state[k]?) ∧
      RegionEmbedding.Visits (decode d) g (half+half) SafeSite := by
  induction n generalizing i b g with
  | zero =>
    have eq : i=8 := by omega
    subst i
    refine ⟨0,g,rfl,entry,?_,markers,ready,fun _ _ => rfl,by intro j hj; omega⟩
    intro j hj
    simpa [show ¬8≤j by omega] using digits j hj
  | succ n ih =>
    have hi : i<8 := by omega
    have ent : g.pos=actualPos l q (decoderEntry shape i) := by simpa [cursor,hi] using entry
    let v:=source bits a i
    let m:=BWriteCall.group groups i v
    let h:=30+BWriteCall.costHalf m 0 (u i) (b i) v
    obtain ⟨x,meter1,pos,digit,marker,readyX,frame,visit1⟩ :=
      LoadBitBody.load_bit all wl ll addr ready ha hi (u i) (b i) ent (digits i hi) (markers i hi v)
    obtain ⟨digitsX,markersX⟩:=load_ready_step sep digits markers i hi v digit marker frame
    obtain ⟨tail,y,meter2,finish,dy,my,ry,fy,visit2⟩ :=
      ih (i+1) (by omega) (setBit b i v) x (pos.trans (after_cursor l q i)) readyX digitsX markersX
    refine ⟨h+tail,y,?_,finish,?_,my,ry,?_,?_⟩
    · have m1 : meter (decode d) (h+h) g=some ⟨x,h,h⟩ := meter1
      have z:=meter_append _ _ _ _ _ _ m1 meter2
      have eq : h+h+(tail+tail)=(h+tail)+(h+tail) := by omega
      rwa [eq] at z
    · intro j hj
      have eq : (if i+1≤j then source bits a j else setBit b i v j) =
        (if i≤j then source bits a j else b j) := by
        unfold setBit
        by_cases ij : i=j
        · subst j; simp [v]
        · by_cases lt : i<j
          · simp [show i+1≤j by omega,show i≤j by omega]
          · simp [show ¬i+1≤j by omega,show ¬i≤j by omega,ij]
      simpa [eq] using dy j hj
    · intro k out
      exact (fy k out).trans (frame k ⟨out.2 i hi v,out.1 i hi⟩)
    · have m1 : meter (decode d) (h+h) g=some ⟨x,h,h⟩ := meter1
      have vv : RegionEmbedding.Visits (decode d) g (h+h) SafeSite := visit1
      have zz:=RegionEmbedding.visits_append m1 vv visit2
      have eq : h+h+(tail+tail)=(h+tail)+(h+tail) := by omega
      rwa [eq] at zz

theorem load_word {d : Compact} {l : Layout} {q : Projection} {groups : Array Group}
    (all : allRegions d l q groups=true) (wl : BWriteCall.linkCheck d groups=true)
    (ll : LoadBitBody.linkCheck d l q groups=true) (sep : separateCheck l groups=true)
    {a : Nat} {bits : List Bool} (ha : a<16) (addr : AddressReady shape a bits)
    (u b : Operand) (g : Config) (entry : g.pos=actualPos l q (loadEntry shape))
    (ready : RamReady l bits g) (digits : Digits u b g) (markers : WriteMarkers groups g) :
    ∃ half y, meter (decode d) (half+half) g=some ⟨y,half,half⟩ ∧
      y.pos=actualPos l q (.exit 0) ∧ Digits u (source bits a) y ∧
      WriteMarkers groups y ∧ RamReady l bits y ∧
      (∀ k, outside groups k → y.state[k]?=g.state[k]?) ∧
      RegionEmbedding.Visits (decode d) g (half+half) SafeSite := by
  have ent : g.pos=cursor l q 0 := entry
  obtain ⟨half,y,m,p,dy,wy,ry,f,visit⟩ := load_tail all wl ll sep ha addr 8 0 (by decide) u b g ent ready digits markers
  exact ⟨half,y,m,p,by simpa using dy,wy,ry,f,visit⟩

#print axioms load_tail
#print axioms load_word
end MarbleCore.LoadWordBody
