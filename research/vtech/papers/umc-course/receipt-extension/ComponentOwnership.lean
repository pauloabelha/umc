import Std.Tactic

/- A native shared-switch has exactly seven active device sites.
Passive mergers, tracks and lifts use separate ID spaces. No physical fit claim. -/
namespace ComponentOwnership

def leafId (site device : Nat) : Nat := 7 * site + device
def owner (id : Nat) : Nat := id / 7
def localDevice (id : Nat) : Nat := id % 7

theorem owner_leaf (site device : Nat) (h : device < 7) :
    owner (leafId site device) = site := by
  simp only [owner, leafId]
  omega

theorem local_leaf (site device : Nat) (h : device < 7) :
    localDevice (leafId site device) = device := by
  simp only [localDevice, leafId]
  omega

theorem expand_decode (id : Nat) : leafId (owner id) (localDevice id) = id := by
  simp only [leafId, owner, localDevice]
  omega

theorem leaf_injective {s t a b : Nat} (ha : a < 7) (hb : b < 7)
    (h : leafId s a = leafId t b) : s = t ∧ a = b := by
  exact ⟨by simpa only [owner_leaf _ _ ha, owner_leaf _ _ hb] using congrArg owner h,
    by simpa only [local_leaf _ _ ha, local_leaf _ _ hb] using congrArg localDevice h⟩

theorem leaf_bound {s d n : Nat} (hs : s < n) (hd : d < 7) :
    leafId s d < 7 * n := by
  unfold leafId
  omega

theorem child_frame {s t d e : Nat} (hd : d < 7) (he : e < 7) (hne : s ≠ t) :
    leafId s d ≠ leafId t e := by
  intro h
  exact hne (leaf_injective hd he h).1

#print axioms owner_leaf
#print axioms local_leaf
#print axioms expand_decode
#print axioms leaf_injective
#print axioms leaf_bound
#print axioms child_frame
end ComponentOwnership
