import Recur
namespace Strip
open BatchCuts
variable {w : Nat} {B : Board w} {u v : Site w} {W : List (Site w)}

def takeAway (L : List (Site w)) (u : Site w) : Nat → List (Site w)
  | 0 => L
  | k+1 => (takeAway L u k).erase u

theorem removed (L : List (Site w)) (u v : Site w) (k : Nat) :
    (takeAway L u k).count v = L.count v - if u = v then k else 0 := by
  induction k with
  | zero => simp [takeAway]
  | succ k ih =>
    rw [takeAway,List.count_erase,ih]
    by_cases h : u = v <;> simp [h,Nat.sub_sub]

theorem shorter (L : List (Site w)) (u : Site w) (k : Nat) (h : k ≤ L.count u) :
    (takeAway L u k).length + k = L.length := by
  induction k with
  | zero => rfl
  | succ k ih =>
    have hm : u ∈ takeAway L u k := List.count_pos_iff.mp (by rw [removed, if_pos rfl]; omega)
    have := List.length_pos_of_mem hm
    have := ih (by omega)
    rw [takeAway,List.length_erase_of_mem hm]; omega

def bags (B : Board w) : List (Site w) → List (Site w)
  | [] => initial B
  | u::W =>
    let k := (dev B u).load
    let batch := match dest B u (count W u) with
      | none => []
      | some y => List.replicate k y
    batch ++ takeAway (bags B W) u k

theorem delivered (B : Board w) (W : List (Site w)) (u v : Site w) :
    (bags B (u::W)).count v =
      (net B).mass u v (count W u) +
       ((bags B W).count v - if u = v then (dev B u).load else 0) := by
  rw [bags]
  cases h : dest B u (count W u) <;> simp [removed,net,h,List.count_replicate]

def Good (B : Board w) (W : List (Site w)) : Prop :=
  ∀ v, (bags B W).count v + count W v * (dev B v).load =
         init B v + incoming (net B) (count W) v

theorem enable_iff (g : Good B W) (u : Site w) :
    Enabled (net B) (init B) (count W) u ↔ (dev B u).load ≤ (bags B W).count u := by
  unfold Enabled
  rw [← g u, Nat.add_mul, Nat.one_mul]
  change count W u * (dev B u).load + (dev B u).load ≤ _ ↔ _
  omega

theorem good (r : Legal (net B) (init B) W) : Good B W := by
  induction r with
  | nil =>
    intro v
    have nil (l : List (Site w)) : fromSites (net B) (count []) v l = 0 := by
      induction l with
      | nil => rfl
      | cons => simp_all [fromSites,count,sent]
    rw [bags,initial_count,incoming,nil]
    simp [count]
  | @fire u W _ en ih =>
    intro v
    have has := (enable_iff ih u).mp en
    rw [delivered,inc_step]
    have eq := ih v
    by_cases h : u = v
    · subst v
      simp only [count,List.count_cons,BEq.rfl,if_true,Nat.add_mul,Nat.one_mul] at *
      omega
    · simp [count,h] at *
      omega

theorem stock (r : Legal (net B) (init B) W) (v : Site w) :
    (bags B W).length + outs B v (count W v) ≤ (initial B).length := by
  induction r with
  | nil => simp [count,bags,outs]
  | @fire u W run en ih =>
    have h := shorter _ _ _ ((enable_iff (good run) u).mp en)
    have p : (dev B u).load > 0 := Nat.succ_pos _
    rw [bags]
    by_cases e : u = v
    · subst v
      have ct : count (u::W) u = count W u + 1 := by simp [count]
      rw [ct,outs]
      cases dest B u (count W u) <;> simp <;> omega
    · have ct : count (u::W) v = count W v := by simp [count,e]
      rw [ct]
      cases dest B u (count W u) <;> simp <;> omega

theorem marked (r : Legal (net B) (init B) W) (h : ∃ u ∈ W, dead B u = true) :
    ∃ y, 0 < (bags B W).count y ∧ dead B y = true := by
  induction r with
  | nil => simp at h
  | @fire u W _ _ ih =>
    by_cases d : dead B u = true
    · obtain ⟨P,hp,cl⟩ := dead_iff.mp d
      obtain ⟨y,e,hy⟩ := cl u hp (count W u)
      refine ⟨y,?_,dead_iff.mpr ⟨P,hy,cl⟩⟩
      rw [delivered]
      simp [net,e,Device.load]; omega
    · obtain ⟨v,mem,hv⟩ := h
      obtain ⟨y,hy,dy⟩ := ih ⟨v,(List.mem_cons.mp mem).resolve_left (by intro e; exact d (e ▸ hv)),hv⟩
      have he : u ≠ y := by intro e; exact d (e.symm ▸ dy)
      refine ⟨y,?_,dy⟩
      rw [delivered,if_neg he]
      omega
end Strip
