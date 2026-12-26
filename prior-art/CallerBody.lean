import RAMBodyBlocks

namespace MarbleCore.CallerBody
open PriorArt Certificate FullImportCheck RippleMeter
open RAMRegions RAMBodyBlocks

def oneBase (m : Group) : Nat := m.banks[0]![0]!.base
def twoBase (m : Group) (v : Nat) : Nat := m.banks[v]![0]!.base

theorem one_shape {d : Compact} {m : Group} (h : oneCheck (decode d) m=true) :
    CheckedRegion.check (CallMarker.bank m.callers.size) (decode d) (oneBase m) (oneOut m) = true := by
  simp only [oneCheck,Bool.and_eq_true] at h
  exact h.2

theorem two_shape {d : Compact} {m : Group} (h : twoCheck (decode d) m=true)
    (v : Nat) (hv : v<2) :
    CheckedRegion.check (ReadMarker.bank m.callers.size) (decode d) (twoBase m v) (twoOut m v) = true := by
  simp only [twoCheck,Bool.and_eq_true] at h
  have z := List.all_eq_true.mp h.2 v (List.mem_range.mpr hv)
  simp only [Bool.and_eq_true] at z
  exact z.2

theorem one_arm {d : Compact} {m : Group} (h : oneCheck (decode d) m=true)
    (i : Nat) (hi : i<m.callers.size) (x : Config)
    (entry : x.pos=CheckedRegion.shifted (oneBase m) (oneOut m) (CallMarker.callerEntry i))
    (ready : (x.state.drop (oneBase m)).take (4*m.callers.size)=CallMarker.store m.callers.size none) :
    ∃ y, Effect (decode d) (oneBase m) (4*m.callers.size) x (oneOut m 1)
      (CallMarker.store m.callers.size (some i)) 3 3 y := by
  let n := m.callers.size
  have sz : (CallMarker.bank m.callers.size).sites.length=4*m.callers.size := CallMarker.bank_length n n
  have z : meter (CallMarker.bank m.callers.size) (3+3)
      ⟨CallMarker.callerEntry i,CallMarker.store m.callers.size none⟩ =
      some ⟨⟨.exit 1,CallMarker.store m.callers.size (some i)⟩,3,3⟩ :=
    CallMarker.arm_bank n n i hi
  obtain ⟨y,ef⟩ := apply_block (one_shape h) entry
    (by simp [sz]) (by simp [sz]) (by simpa [sz,n] using ready) z
  exact ⟨y,by simpa [sz,n,CheckedRegion.shifted] using ef⟩

theorem one_return {d : Compact} {m : Group} (h : oneCheck (decode d) m=true)
    (i : Nat) (hi : i<m.callers.size) (x : Config)
    (entry : x.pos=CheckedRegion.shifted (oneBase m) (oneOut m) (CallMarker.scanEntry m.callers.size))
    (ready : (x.state.drop (oneBase m)).take (4*m.callers.size)=CallMarker.store m.callers.size (some i)) :
    ∃ y, Effect (decode d) (oneBase m) (4*m.callers.size) x (oneOut m (i+2))
      (CallMarker.store m.callers.size none) (4*(m.callers.size-1-i)+1) (4*(m.callers.size-1-i)+1) y := by
  let n := m.callers.size
  have sz : (CallMarker.bank m.callers.size).sites.length=4*m.callers.size := CallMarker.bank_length n n
  have z := CallMarker.return_bank n n i hi
  have count : 8*(n-1-i)+2=(4*(n-1-i)+1)+(4*(n-1-i)+1) := by omega
  rw [count] at z
  change meter (CallMarker.bank m.callers.size) _ _ = _ at z
  obtain ⟨y,ef⟩ := apply_block (one_shape h) entry
    (by simp [sz,n]) (by simp [sz,n]) (by simpa [sz,n] using ready) z
  exact ⟨y,by simpa [sz,n,CheckedRegion.shifted] using ef⟩

theorem two_arm {d : Compact} {m : Group} (h : twoCheck (decode d) m=true)
    (v i : Nat) (hv : v<2) (hi : i<m.callers.size) (x : Config)
    (entry : x.pos=CheckedRegion.shifted (twoBase m v) (twoOut m v) (ReadMarker.callerEntry i))
    (ready : (x.state.drop (twoBase m v)).take (6*m.callers.size)=ReadMarker.store m.callers.size none) :
    ∃ y, Effect (decode d) (twoBase m v) (6*m.callers.size) x (twoOut m v (3*i+2))
      (ReadMarker.store m.callers.size (some i)) 3 3 y := by
  let n := m.callers.size
  have sz : (ReadMarker.bank m.callers.size).sites.length=6*m.callers.size := ReadMarker.bank_length n n
  have z : meter (ReadMarker.bank m.callers.size) (3+3)
      ⟨ReadMarker.callerEntry i,ReadMarker.store m.callers.size none⟩ =
      some ⟨⟨.exit (3*i+2),ReadMarker.store m.callers.size (some i)⟩,3,3⟩ :=
    ReadMarker.arm_bank n n i hi
  obtain ⟨y,ef⟩ := apply_block (two_shape h v hv) entry
    (by simp [sz]) (by simp [sz]) (by simpa [sz,n] using ready) z
  exact ⟨y,by simpa [sz,n,CheckedRegion.shifted] using ef⟩

theorem two_return {d : Compact} {m : Group} (h : twoCheck (decode d) m=true)
    (v i : Nat) (hv : v<2) (hi : i<m.callers.size) (x : Config)
    (entry : x.pos=CheckedRegion.shifted (twoBase m v) (twoOut m v) (ReadMarker.scanEntry m.callers.size))
    (ready : (x.state.drop (twoBase m v)).take (6*m.callers.size)=ReadMarker.store m.callers.size (some i)) :
    ∃ y, Effect (decode d) (twoBase m v) (6*m.callers.size) x (twoOut m v (3*i+1))
      (ReadMarker.store m.callers.size none) (6*(m.callers.size-1-i)+1) (6*(m.callers.size-1-i)+1) y := by
  let n := m.callers.size
  have sz : (ReadMarker.bank m.callers.size).sites.length=6*m.callers.size := ReadMarker.bank_length n n
  have z := ReadMarker.return_bank n n i hi
  have count : 12*(n-1-i)+2=(6*(n-1-i)+1)+(6*(n-1-i)+1) := by omega
  rw [count] at z
  change meter (ReadMarker.bank m.callers.size) _ _ = _ at z
  obtain ⟨y,ef⟩ := apply_block (two_shape h v hv) entry
    (by simp [sz,n]) (by simp [sz,n]) (by simpa [sz,n] using ready) z
  exact ⟨y,by simpa [sz,n,CheckedRegion.shifted] using ef⟩

theorem two_clear {d : Compact} {m : Group} (h : twoCheck (decode d) m=true)
    (v i : Nat) (hv : v<2) (hi : i<m.callers.size) (x : Config)
    (entry : x.pos=CheckedRegion.shifted (twoBase m v) (twoOut m v) (ReadMarker.clearEntry i))
    (ready : (x.state.drop (twoBase m v)).take (6*m.callers.size)=ReadMarker.store m.callers.size (some i)) :
    ∃ y, Effect (decode d) (twoBase m v) (6*m.callers.size) x (twoOut m v (3*i+3))
      (ReadMarker.store m.callers.size none) 5 5 y := by
  let n := m.callers.size
  have sz : (ReadMarker.bank m.callers.size).sites.length=6*m.callers.size := ReadMarker.bank_length n n
  have z : meter (ReadMarker.bank m.callers.size) (5+5)
      ⟨ReadMarker.clearEntry i,ReadMarker.store m.callers.size (some i)⟩ =
      some ⟨⟨.exit (3*i+3),ReadMarker.store m.callers.size none⟩,5,5⟩ :=
    ReadMarker.clear_bank n n i hi
  obtain ⟨y,ef⟩ := apply_block (two_shape h v hv) entry
    (by simp [sz]) (by simp [sz]) (by simpa [sz,n] using ready) z
  exact ⟨y,by simpa [sz,n,CheckedRegion.shifted] using ef⟩

#print axioms one_arm
#print axioms one_return
#print axioms two_arm
#print axioms two_return
#print axioms two_clear
end MarbleCore.CallerBody
