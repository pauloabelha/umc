import Marbly8CanonicalRAM
import StoreWordBody
set_option maxRecDepth 4096
namespace MarbleCore.Marbly8Canonical
open PriorArt Certificate HierarchicalReceipt Common FullImportCheck RippleMeter
open MarbleCore.Marbly8Checked MarbleCore.Marbly8RAMProjection
open MarbleCore.RAMDecoderBody MarbleCore.RAMRegions MarbleCore.WordReady MarbleCore.CallerBody
open MarbleCore.SerialRAMGenerator

theorem patch_length (a i : Nat) (b : Operand) (bits : List Bool) (n : Nat) :
    (StoreWordBody.patch a i b bits n).length=bits.length := by
  induction n generalizing i bits with
  | zero => rfl
  | succ n ih => simp [StoreWordBody.patch,ih]

theorem patch_at (a i n : Nat) (b : Operand) (bits : List Bool)
    (ha : a<16) (h : i+n≤8) (len : bits.length=496) (r : Nat) :
    (StoreWordBody.patch a i b bits n)[r]?=
      if 360+8*a+i≤r ∧ r<360+8*a+i+n then some (b (r-(360+8*a))) else bits[r]? := by
  induction n generalizing i bits with
  | zero => rw [StoreWordBody.patch,if_neg (by omega)]
  | succ n ih =>
    rw [StoreWordBody.patch,ih (i+1) _ (by omega) (by simp [len])]
    have me : mem shape a i=360+8*a+i := rfl
    rw [me,List.getElem?_set]
    by_cases hit : r=360+8*a+i
    · have a1 : ¬(360+8*a+(i+1)≤r ∧ r<360+8*a+(i+1)+n) := by omega
      have a2 : 360+8*a+i≤r ∧ r<360+8*a+i+(n+1) := by omega
      rw [if_neg a1,if_pos hit.symm,if_pos (by omega : 360+8*a+i<bits.length),if_pos a2]
      rw [show r-(360+8*a)=i by omega]
    · by_cases within : 360+8*a+(i+1)≤r ∧ r<360+8*a+(i+1)+n
      · rw [if_pos within,if_pos (by omega : 360+8*a+i≤r ∧ r<360+8*a+i+(n+1))]
      · rw [if_neg within,if_neg (Ne.symm hit),if_neg (by omega : ¬(360+8*a+i≤r ∧ r<360+8*a+i+(n+1)))]

theorem ramBits_store (rom : Array Word) (s : State) (a : Nat)
    (ha : a<16) (bound : a<s.mem.size) :
    StoreWordBody.patch a 0 (fun j => bit s.b j==1) (ramBits rom s) 8 =
      ramBits rom {s with mem:=s.mem.set! a s.b} := by
  apply List.ext_getElem?
  intro r
  rw [patch_at a 0 8 _ _ ha (by decide) (by simp [ramBits])]
  by_cases hr : r<496
  · rw [ramBits_at _ _ _ hr,ramBits_at _ _ _ hr]
    unfold ramSymbol
    by_cases ad : r<360
    · rw [if_pos ad,if_neg (by omega : ¬(360+8*a+0≤r ∧ r<360+8*a+0+8))]
      unfold addressSource
      simp only [evaluate]
    · simp only [if_neg ad]
      by_cases me : r<488
      · rw [if_pos me]
        have eq : (360+8*a+0≤r ∧ r<360+8*a+0+8) ↔ (r-360)/8=a := by omega
        by_cases same : (r-360)/8=a
        · rw [if_pos (eq.mpr same)]
          simp only [same,evaluate]
          have get : (s.mem.set! a s.b)[a]! = s.b := by
            rw [getElem!_pos _ _ (by simpa [Array.set!,Array.size_setIfInBounds] using bound)]
            simp [Array.set!]
          rw [get]
          have k : r-(360+8*a)=(r-360)%8 := by omega
          rw [k]
        · rw [if_neg (fun h => same (eq.mp h))]
          simp only [evaluate]
          have get : (s.mem.set! a s.b)[(r-360)/8]! = s.mem[(r-360)/8]! := by
            simp only [Array.getElem!_eq_getD,Array.getD_eq_getD_getElem?,Array.set!,
              Array.getElem?_setIfInBounds,if_neg (Ne.symm same)]
          rw [get]
      · rw [if_neg me,if_neg (by omega : ¬(360+8*a+0≤r ∧ r<360+8*a+0+8))]
        rfl
  · have q : ¬(360+8*a+0≤r ∧ r<360+8*a+0+8) := by omega
    rw [if_neg q]
    have l1 : (ramBits rom s)[r]?=none := List.getElem?_eq_none_iff.mpr (by simp [ramBits]; omega)
    have l2 : (ramBits rom {s with mem:=s.mem.set! a s.b})[r]?=none :=
      List.getElem?_eq_none_iff.mpr (by simp [ramBits]; omega)
    rw [l1,l2]

/-- If two actual retained states have identical ready slices throughout
RAM and identical outside frame then they are the same full state. -/
theorem ram_frame_eq {l : Layout} {bits : List Bool} {x y : Config}
    (hx : RamReady l bits x) (hy : RamReady l bits y)
    (frame : ∀ k, k<l.ramBase ∨ l.ramBase+7808≤k → y.state[k]?=x.state[k]?) :
    y.state=x.state := by
  apply List.ext_getElem?
  intro k
  by_cases inside : l.ramBase≤k ∧ k<l.ramBase+7808
  · let r := (k-l.ramBase)/16
    let j := (k-l.ramBase)%16
    have hr : r<488 := by dsimp [r]; omega
    have hj : j<16 := by dsimp [j]; omega
    have eq : l.ramBase+16*r+j=k := by dsimp [r,j]; omega
    have z := congrArg (fun s : List Nat => s[j]?) ((hy r hr).trans (hx r hr).symm)
    simpa [List.getElem?_take,hj,List.getElem?_drop,eq] using z
  · exact frame k (by omega)

theorem replace_outside {old middle : List Nat} {base : Nat} (bound : base≤old.length)
    (k : Nat) (out : k<base ∨ base+middle.length≤k) :
    (old.take base++middle++old.drop (base+middle.length))[k]?=old[k]? := by
  have plen : (old.take base).length=base := by simp [List.length_take,Nat.min_eq_left bound]
  rcases out with lt|ge
  · rw [List.getElem?_append_left (by simp [plen]; omega),List.getElem?_append_left (by omega),List.getElem?_take,if_pos lt]
  · rw [List.getElem?_append_right (by simp [plen]; omega),List.getElem?_drop]
    congr 1
    simp [plen]
    omega

private theorem flat_length {α β : Type} (xs : List α) (f : α → List β) (n : Nat)
    (h : ∀ x, (f x).length=n) : (xs.flatMap f).length=xs.length*n := by
  induction xs with
  | nil => simp
  | cons a as ih => simp [h,ih,Nat.add_mul,Nat.add_comm]

theorem ramRegionPlan_length {l : Layout} (h : l.addressBitSites.size=360) :
    (ramRegionPlan l).length=7808 := by
  unfold ramRegionPlan addressRegionPlan
  rw [h,List.length_append,flat_length _ _ 16 (by intro; rfl)]
  rw [flat_length _ _ 128 (by
    intro a
    rw [flat_length _ _ 16 (by intro; rfl),List.length_range])]
  simp only [List.length_range]

theorem canonical_RAM_outside {l : Layout} (h : ramOwnCheck l=true)
    (rom : Array Word) (s : State) (a : Nat) (mem : Array Nat) (k : Nat)
    (out : k<l.ramBase ∨ l.ramBase+7808≤k) :
    (canonical l rom {s with addr:=a,mem:=mem}).toList[k]? =
      (canonical l rom s).toList[k]? := by
  rw [canonical_RAM_patch h]
  have hc := h
  simp only [ramOwnCheck,Bool.and_eq_true,beq_iff_eq,regionOwnCheck] at hc
  have sl := slice_sound hc.2.1 rom s
  have ll := ramRegionPlan_length hc.1
  have len := congrArg List.length sl
  rw [List.length_take,List.length_drop,List.length_map,ll] at len
  have base : l.ramBase≤(canonical l rom s).toList.length := by omega
  have ml : ((ramRegionPlan l).map (evaluate rom {s with addr:=a,mem:=mem})).length=7808 := by
    simp only [List.length_map,ll]
  simpa only [List.length_map] using replace_outside base k
    (middle:=(ramRegionPlan l).map (evaluate rom {s with addr:=a,mem:=mem})) (by rwa [ml])

theorem canonical_store_post {l : Layout} (h : ramCellsCheck l=true)
    (own : ramOwnCheck l=true) (rom : Array Word) (s : State) (a : Nat)
    (ha : a<16) (bound : a<s.mem.size)
    (y : Config) (rdy : RamReady l
      (StoreWordBody.patch a 0 (fun j => bit s.b j==1) (ramBits rom s) 8) y)
    (frame : ∀ k, k<l.ramBase ∨ l.ramBase+7808≤k →
      y.state[k]?=(canonical l rom s).toList[k]?) :
    y.state=(canonical l rom {s with mem:=s.mem.set! a s.b}).toList := by
  rw [ramBits_store rom s a ha bound] at rdy
  have x := canonical_ramReady h rom {s with mem:=s.mem.set! a s.b} y.pos
  apply ram_frame_eq x rdy
  intro k out
  exact (frame k out).trans (canonical_RAM_outside own rom s s.addr (s.mem.set! a s.b) k out).symm

theorem equal_in_slice {x y : List Nat} {base width k : Nat}
    (h : (x.drop base).take width=(y.drop base).take width)
    (inside : base≤k ∧ k<base+width) : x[k]?=y[k]? := by
  let j:=k-base
  have hj : j<width := by dsimp [j]; omega
  have eq : base+j=k := by dsimp [j]; omega
  have z := congrArg (fun t : List Nat => t[j]?) h
  simpa [List.getElem?_take,hj,List.getElem?_drop,eq] using z

theorem aluRegionPlan_length : aluRegionPlan.length=2912 := by
  unfold aluRegionPlan
  rw [flat_length _ _ 364 (by
    intro k
    simp only [List.length_append,List.length_map,cellPlan,List.length_cons,List.length_nil]
    decide)]
  rfl

theorem canonical_AB_outside {l : Layout} (h : aluOwnCheck l=true)
    (rom : Array Word) (s : State) (a b : Nat) (k : Nat) (out : 2912≤k) :
    (canonical l rom {s with a:=a,b:=b}).toList[k]?=(canonical l rom s).toList[k]? := by
  rw [canonical_AB_patch h,aluRegionPlan_length]
  have ll : (aluRegionPlan.map (evaluate rom {s with a:=a,b:=b})).length=2912 := by
    simp only [List.length_map,aluRegionPlan_length]
  rw [List.getElem?_append_right (by rwa [ll]),List.getElem?_drop,ll]
  rw [show 2912+(k-2912)=k by omega]

theorem canonical_load_post {l : Layout} {groups : Array Group}
    (hd : digitsCheck l=true) (hm : markerChecks l groups=true) (own : aluOwnCheck l=true)
    (rom : Array Word) (s : State) (a : Nat) (ha : a<16)
    (y : Config)
    (digits : Digits (fun i => bit s.a i==1) (LoadWordBody.source (ramBits rom s) a) y)
    (markers : WriteMarkers groups y)
    (frame : ∀ k, LoadWordBody.outside groups k →
      y.state[k]?=(canonical l rom s).toList[k]?) :
    y.state=(canonical l rom {s with b:=s.mem[a]!}).toList := by
  let x : Config := ⟨y.pos,(canonical l rom {s with b:=s.mem[a]!}).toList⟩
  have dx := canonical_digits hd rom {s with b:=s.mem[a]!} y.pos
  have mx := canonical_writeMarkers hm rom {s with b:=s.mem[a]!} y.pos
  apply List.ext_getElem?
  intro k
  by_cases hit : ∃ i, i<8 ∧ BWriteCall.digitBase i≤k ∧ k<BWriteCall.digitBase i+364
  · obtain ⟨i,hi,inside⟩ := hit
    have a := digits i hi
    have b := dx i hi
    simp only [LoadWordBody.source,canonical_ram_source rom s _ _ ha hi] at a
    exact equal_in_slice (a.trans b.symm) inside
  · by_cases mt : ∃ i, i<8 ∧ ∃ v : Bool, let m := BWriteCall.group groups i v
      oneBase m≤k ∧ k<oneBase m+4*m.callers.size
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
      exact (frame k out).trans (canonical_AB_outside own rom s s.a s.mem[a]! k high).symm

theorem addressReady_lookup {a r : Nat} {bits bits' : List Bool}
    (h : AddressReady shape a bits) (h' : AddressReady shape a bits') (hr : r<360) :
    bits[r]?=bits'[r]? := by
  have table : ∀ h : Fin 15, ∃ d : Fin 4, ∃ p : Fin 8,
      p.val<2^d.val ∧ heap d.val p.val=h.val := by decide
  obtain ⟨d,p,pl,he⟩ := table ⟨r%15,by omega⟩
  let ctx:=r/15
  have cl : ctx<contexts shape := by change ctx<24; unfold ctx; omega
  have dl : d.val<shape.k := d.isLt
  have eq : node shape ctx (heap d.val p.val)=r := by
    rw [he]
    change ctx*15+r%15=r
    unfold ctx
    omega
  have a := h.2 ctx d.val p.val cl dl pl
  have b := h'.2 ctx d.val p.val cl dl pl
  rw [eq] at a b
  exact a.trans b.symm

theorem addressRegionPlan_length {l : Layout} (h : l.addressBitSites.size=360) :
    (addressRegionPlan l).length=5760 := by
  unfold addressRegionPlan
  rw [h,flat_length _ _ 16 (by intro; rfl)]
  rfl

theorem canonical_address_outside {l : Layout} (h : addressOwnCheck l=true)
    (len : l.addressBitSites.size=360) (rom : Array Word) (s : State)
    (a k : Nat) (out : k<l.ramBase ∨ l.ramBase+5760≤k) :
    (canonical l rom {s with addr:=a}).toList[k]?=(canonical l rom s).toList[k]? := by
  rw [canonical_address_patch h]
  have hc := h
  simp only [addressOwnCheck,regionOwnCheck,Bool.and_eq_true] at hc
  have sl := slice_sound hc.1 rom s
  have ll := addressRegionPlan_length len
  have len := congrArg List.length sl
  rw [List.length_take,List.length_drop,List.length_map,ll] at len
  have base : l.ramBase≤(canonical l rom s).toList.length := by omega
  have ml : ((addressRegionPlan l).map (evaluate rom {s with addr:=a})).length=5760 := by
    simp only [List.length_map,ll]
  simpa only [List.length_map] using replace_outside base k
    (middle:=(addressRegionPlan l).map (evaluate rom {s with addr:=a})) (by rwa [ml])

theorem canonical_address_post {l : Layout} (h : ramCellsCheck l=true)
    (own : addressOwnCheck l=true) (len : l.addressBitSites.size=360)
    (rom : Array Word) (s : State) (a : Nat) (y : Config) (bits : List Bool)
    (rdy : RamReady l bits y) (adr : AddressReady shape a bits)
    (frame : ∀ k, k<l.ramBase ∨ l.ramBase+5760≤k →
      y.state[k]?=(canonical l rom s).toList[k]?) :
    y.state=(canonical l rom {s with addr:=a}).toList := by
  let x : Config := ⟨y.pos,(canonical l rom {s with addr:=a}).toList⟩
  have rd := canonical_ramReady h rom {s with addr:=a} y.pos
  have ar := canonical_addressReady rom {s with addr:=a}
  apply List.ext_getElem?
  intro k
  by_cases inside : l.ramBase≤k ∧ k<l.ramBase+5760
  · let r := (k-l.ramBase)/16
    have hr : r<360 := by dsimp [r]; omega
    have bi := addressReady_lookup adr ar hr
    have bi' : bits[r]! = (ramBits rom {s with addr:=a})[r]! := by
      rw [LawfulGetElem.getElem!_def,LawfulGetElem.getElem!_def,bi]
    have same : (y.state.drop (l.ramBase+16*r)).take 16 = (x.state.drop (l.ramBase+16*r)).take 16 := by
      rw [rdy r (by omega),bi',rd r (by omega)]
    exact equal_in_slice same (by dsimp [r]; omega)
  · exact (frame k (by omega)).trans (canonical_address_outside own len rom s a k (by omega)).symm

#print axioms canonical_address_post
#print axioms canonical_load_post
#print axioms canonical_store_post
#print axioms ramBits_store
#print axioms ram_frame_eq
end MarbleCore.Marbly8Canonical
