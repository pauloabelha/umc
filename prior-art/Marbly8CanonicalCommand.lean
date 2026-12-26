import Marbly8CanonicalRAMPost
import CommandStatic
namespace MarbleCore.Marbly8Canonical
open PriorArt Certificate HierarchicalReceipt Common FullImportCheck RippleMeter
open MarbleCore.Marbly8Checked MarbleCore.Marbly8RAMProjection
open MarbleCore.RAMDecoderBody MarbleCore.RAMRegions MarbleCore.WordReady MarbleCore.CallerBody
open MarbleCore.CommandBody
open MarbleCore.SerialRAMGenerator

def commandMarkerCheck (l : Layout) (gs : Array Group) : Bool :=
  let p := plan l
  (List.range 10).all (fun o =>
    let m := CommandStatic.group gs o
    sliceCheck p (oneBase m) ((CallMarker.store m.callers.size none).map Source.literal))

theorem canonical_command_idle {l : Layout} {gs : Array Group}
    (h : commandMarkerCheck l gs=true) (o : Nat) (ho : o<10)
    (rom : Array Word) (s : State) (pos : Position) :
    idle (CommandStatic.group gs o) ⟨pos,(canonical l rom s).toList⟩ := by
  have ck := List.all_eq_true.mp h o (List.mem_range.mpr ho)
  have eq := slice_sound ck rom s
  simpa [idle,List.map_map,Function.comp_def,evaluate] using eq

theorem command_frame_slice {m : Group} {x y : Config} (h : frame m x y)
    {base n : Nat} (sep : disj (oneBase m) (4*m.callers.size) base n) :
    (y.state.drop base).take n=(x.state.drop base).take n := by
  apply List.ext_getElem?
  intro j
  by_cases lt : j<n
  · have out : base+j<oneBase m ∨ oneBase m+4*m.callers.size≤base+j := by
      unfold disj at sep
      omega
    simpa [List.getElem?_take,lt,List.getElem?_drop] using h (base+j) out
  · simp [List.getElem?_take,lt]

theorem frame_ram_ready {l : Layout} {m : Group} {bits : List Bool} {x y : Config}
    (sep : l.ramBase+7808≤oneBase m) (fr : frame m x y) (rd : RamReady l bits x) :
    RamReady l bits y := by
  intro r hr
  have dis : disj (oneBase m) (4*m.callers.size) (l.ramBase+16*r) 16 :=
    Or.inr (by omega)
  exact (command_frame_slice fr dis).trans (rd r hr)

theorem frame_digits {l : Layout} {m : Group} {u b : Operand} {x y : Config}
    (base : 2912≤l.ramBase) (sep : l.ramBase+7808≤oneBase m)
    (fr : frame m x y) (rd : Digits u b x) :
    Digits u b y := by
  intro i hi
  have dis : disj (oneBase m) (4*m.callers.size) (BWriteCall.digitBase i) 364 :=
    Or.inr (by unfold BWriteCall.digitBase; omega)
  exact (command_frame_slice fr dis).trans (rd i hi)

theorem frame_write_markers {gs : Array Group} {m : Group} {x y : Config}
    (sep : ∀ i, i<8 → ∀ v : Bool, let w:=BWriteCall.group gs i v
      disj (oneBase m) (4*m.callers.size) (oneBase w) (4*w.callers.size))
    (fr : frame m x y) (rd : WriteMarkers gs x) :
    WriteMarkers gs y := by
  intro i hi v
  exact (command_frame_slice fr (sep i hi v)).trans (rd i hi v)

theorem frame_read_markers {gs : Array Group} {m : Group} {x y : Config}
    (sep : ∀ i, i<8 → ∀ side, side<2 → let r:=BReadCall.group gs i
      disj (oneBase m) (4*m.callers.size) (twoBase r side) (BReadCall.width r))
    (fr : frame m x y) (rd : ReadMarkers gs x) :
    ReadMarkers gs y := by
  intro i hi side hs
  exact (command_frame_slice fr (sep i hi side hs)).trans (rd i hi side hs)

/-- In-flight caller states are equivalent to the canonical boundary image
outside their owned bank; the bank itself is not silently reset. -/
def canonicalExcept (m : Group) (l : Layout) (rom : Array Word) (s : State) (x : Config) : Prop :=
  frame m ⟨x.pos,(canonical l rom s).toList⟩ x

theorem canonicalExcept_frame {m : Group} {l : Layout} {rom : Array Word} {s : State}
    {x y : Config} (fr : frame m x y) (pre : canonicalExcept m l rom s x) :
    canonicalExcept m l rom s y := by
  intro k out
  exact (fr k out).trans (pre k out)

theorem canonicalExcept_close {m : Group} {l : Layout} {rom : Array Word} {s : State}
    {x : Config} (fr : canonicalExcept m l rom s x) (rd : idle m x)
    (expected : idle m ⟨x.pos,(canonical l rom s).toList⟩) :
    x.state=(canonical l rom s).toList := by
  apply List.ext_getElem?
  intro k
  by_cases inside : oneBase m≤k ∧ k<oneBase m+4*m.callers.size
  · exact equal_in_slice (rd.trans expected.symm) inside
  · exact fr k (by omega)

theorem command_frame_arm {m : Group} {x y : Config} (fr : frame m x y)
    {gs : Array Group} {l : Layout} (o : Nat) (hm : m=CommandStatic.group gs o)
    {d : Compact} {q : Projection} (ck : CommandStatic.check d l q gs=true) (ho : o<10)
    (base : 2912≤l.ramBase) (bits : List Bool) (u b : Operand)
    (rr : RamReady l bits x) (dr : Digits u b x)
    (wm : WriteMarkers gs x) (rm : ReadMarkers gs x) :
    RamReady l bits y ∧ Digits u b y ∧ WriteMarkers gs y ∧ ReadMarkers gs y := by
  subst m
  have sep := (CommandStatic.sound ck o ho).2.2.2.2
  refine ⟨frame_ram_ready sep fr rr,frame_digits base sep fr dr,?_,?_⟩
  · exact frame_write_markers (fun i hi v => (CommandStatic.separate_sound ck o i ho hi v 0 (by decide)).1) fr wm
  · exact frame_read_markers (fun i hi side hs => (CommandStatic.separate_sound ck o i ho hi false side hs).2) fr rm

theorem canonical_load_except {l : Layout} {groups : Array Group} {m : Group}
    (hd : digitsCheck l=true) (hm : markerChecks l groups=true) (own : aluOwnCheck l=true)
    (rom : Array Word) (s : State) (a : Nat) (ha : a<16)
    (x y : Config) (pre : canonicalExcept m l rom s x)
    (digits : Digits (fun i => bit s.a i==1) (LoadWordBody.source (ramBits rom s) a) y)
    (markers : WriteMarkers groups y)
    (fr : ∀ k, LoadWordBody.outside groups k → y.state[k]?=x.state[k]?) :
    canonicalExcept m l rom {s with b:=s.mem[a]!} y := by
  have dx := canonical_digits hd rom {s with b:=s.mem[a]!} y.pos
  have mx := canonical_writeMarkers hm rom {s with b:=s.mem[a]!} y.pos
  intro k kout
  by_cases hit : ∃ i, i<8 ∧ BWriteCall.digitBase i≤k ∧ k<BWriteCall.digitBase i+364
  · obtain ⟨i,hi,inside⟩ := hit
    have a := digits i hi
    have b := dx i hi
    simp only [LoadWordBody.source,canonical_ram_source rom s _ _ ha hi] at a
    exact equal_in_slice (a.trans b.symm) inside
  · by_cases mt : ∃ i, i<8 ∧ ∃ v : Bool, let w := BWriteCall.group groups i v
      oneBase w≤k ∧ k<oneBase w+4*w.callers.size
    · obtain ⟨i,hi,v,inside⟩ := mt
      exact equal_in_slice ((markers i hi v).trans (mx i hi v).symm) inside
    · have out : LoadWordBody.outside groups k := by
        constructor
        · intro i hi
          by_cases h : BWriteCall.digitBase i≤k ∧ k<BWriteCall.digitBase i+364
          · exact False.elim (hit ⟨i,hi,h⟩)
          · omega
        · intro i hi v
          have h : ¬(oneBase (BWriteCall.group groups i v)≤k ∧ k<oneBase (BWriteCall.group groups i v)+4*(BWriteCall.group groups i v).callers.size) := fun h => mt ⟨i,hi,v,h⟩
          omega
      have high : 2912≤k := by
        by_cases kl : k<2912
        · let i:=7-k/364
          have il : i<8 := by unfold i; omega
          have eq : BWriteCall.digitBase i=364*(k/364) := by unfold BWriteCall.digitBase i; omega
          exact False.elim (hit ⟨i,il,by rw [eq]; omega⟩)
        · omega
      exact ((fr k out).trans (pre k kout)).trans (canonical_AB_outside own rom s s.a s.mem[a]! k high).symm

theorem canonical_store_except {l : Layout} {m : Group}
    (h : ramCellsCheck l=true) (own : ramOwnCheck l=true)
    (rom : Array Word) (s : State) (a : Nat) (ha : a<16) (bound : a<s.mem.size)
    (x y : Config) (pre : canonicalExcept m l rom s x)
    (rdy : RamReady l (StoreWordBody.patch a 0 (fun j => bit s.b j==1) (ramBits rom s) 8) y)
    (fr : ∀ k, k<l.ramBase ∨ l.ramBase+7808≤k → y.state[k]?=x.state[k]?) :
    canonicalExcept m l rom {s with mem:=s.mem.set! a s.b} y := by
  rw [ramBits_store rom s a ha bound] at rdy
  have rd := canonical_ramReady h rom {s with mem:=s.mem.set! a s.b} y.pos
  intro k kout
  by_cases inside : l.ramBase≤k ∧ k<l.ramBase+7808
  · let r:=(k-l.ramBase)/16
    have hr : r<488 := by dsimp [r]; omega
    exact equal_in_slice ((rdy r hr).trans (rd r hr).symm) (by dsimp [r]; omega)
  · exact ((fr k (by omega)).trans (pre k kout)).trans
      (canonical_RAM_outside own rom s s.addr (s.mem.set! a s.b) k (by omega)).symm

theorem canonical_address_except {l : Layout} {m : Group} (h : ramCellsCheck l=true)
    (own : addressOwnCheck l=true) (len : l.addressBitSites.size=360)
    (rom : Array Word) (s : State) (a : Nat) (x y : Config) (bits : List Bool)
    (pre : canonicalExcept m l rom s x)
    (rdy : RamReady l bits y) (adr : AddressReady shape a bits)
    (fr : ∀ k, k<l.ramBase ∨ l.ramBase+5760≤k → y.state[k]?=x.state[k]?) :
    canonicalExcept m l rom {s with addr:=a} y := by
  let z : Config := ⟨y.pos,(canonical l rom {s with addr:=a}).toList⟩
  have rd := canonical_ramReady h rom {s with addr:=a} y.pos
  have ar := canonical_addressReady rom {s with addr:=a}
  intro k kout
  by_cases inside : l.ramBase≤k ∧ k<l.ramBase+5760
  · let r := (k-l.ramBase)/16
    have hr : r<360 := by dsimp [r]; omega
    have bi := addressReady_lookup adr ar hr
    have bi' : bits[r]! = (ramBits rom {s with addr:=a})[r]! := by
      rw [LawfulGetElem.getElem!_def,LawfulGetElem.getElem!_def,bi]
    have same : (y.state.drop (l.ramBase+16*r)).take 16 = (z.state.drop (l.ramBase+16*r)).take 16 := by
      rw [rdy r (by omega),bi',rd r (by omega)]
    exact equal_in_slice same (by dsimp [r]; omega)
  · exact ((fr k (by omega)).trans (pre k kout)).trans
      (canonical_address_outside own len rom s a k (by omega)).symm

/-- Raw body may write its own regions, but every site of the armed
outer marker remains unchanged, established from the static separation
certificate and the body's actual frame. -/
theorem armed_after_body {m : Group} {x y : Config} {j : Nat}
    (armedPre : armed m j x)
    (fr : ∀ k, oneBase m≤k → k<oneBase m+4*m.callers.size → y.state[k]?=x.state[k]?) :
    armed m j y := by
  unfold armed at *
  rw [←armedPre]
  apply List.ext_getElem?
  intro k
  by_cases lt : k<4*m.callers.size
  · simpa [List.getElem?_take,lt,List.getElem?_drop] using
      fr (oneBase m+k) (by omega) (by omega)
  · simp [List.getElem?_take,lt]

theorem armed_after_load {d : Compact} {l : Layout} {q : Projection} {groups : Array Group}
    (ck : CommandStatic.check d l q groups=true)
    (base : 2912≤l.ramBase) (o j : Nat) (ho : o<10)
    (x y : Config) (arm : armed (CommandStatic.group groups o) j x)
    (fr : ∀ k, LoadWordBody.outside groups k → y.state[k]?=x.state[k]?) :
    armed (CommandStatic.group groups o) j y := by
  let m:=CommandStatic.group groups o
  have sep := (CommandStatic.sound ck o ho).2.2.2.2
  apply armed_after_body arm
  intro k low high
  apply fr
  constructor
  · intro i hi
    unfold BWriteCall.digitBase
    omega
  · intro i hi v
    have z := (CommandStatic.separate_sound ck o i ho hi v 0 (by decide)).1
    unfold disj at z
    omega

theorem armed_after_RAM {d : Compact} {l : Layout} {q : Projection} {groups : Array Group}
    (ck : CommandStatic.check d l q groups=true)
    (o j : Nat) (ho : o<10) (x y : Config)
    (arm : armed (CommandStatic.group groups o) j x)
    (fr : ∀ k, k<l.ramBase ∨ l.ramBase+7808≤k → y.state[k]?=x.state[k]?) :
    armed (CommandStatic.group groups o) j y := by
  have sep := (CommandStatic.sound ck o ho).2.2.2.2
  apply armed_after_body arm
  intro k low _
  exact fr k (Or.inr (by omega))

#print axioms armed_after_load
#print axioms armed_after_RAM
#print axioms canonical_load_except
#print axioms canonical_store_except
#print axioms canonical_address_except
#print axioms canonical_command_idle
#print axioms command_frame_arm
#print axioms canonicalExcept_close
end MarbleCore.Marbly8Canonical
