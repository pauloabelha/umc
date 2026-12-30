import Model
namespace Strip
open BatchCuts
variable {w : Nat} {B : Board w}

private theorem cntMap {A C : Type} [BEq A] [LawfulBEq A] [BEq C] [LawfulBEq C]
    (f : A → C) (a : A) (b : C) (h : ∀ x, f x = b ↔ x = a) (xs : List A) :
    (xs.map f).count b = xs.count a := by
  induction xs with
  | nil => rfl
  | cons x xs ih =>
    rw [List.map_cons,List.count_cons,List.count_cons,ih]
    have e : (f x == b) = (x == a) := Bool.eq_iff_iff.mpr (by rw [beq_iff_eq, beq_iff_eq,h])
    rw [e]

theorem lane_count (j : Lane w) : (List.finRange w).count j = 1 := by
  induction w with
  | zero => exact Fin.elim0 j
  | succ w ih =>
    rw [List.finRange_succ]
    refine Fin.cases ?_ (fun k => ?_) j
    · simp [List.count_eq_zero]; exact fun x _ => Fin.succ_ne_zero x
    · rw [List.count_cons,cntMap Fin.succ k k.succ (by simp)]
      simp [ih,Ne.symm (Fin.succ_ne_zero k)]

theorem lane_all (j : Lane w) : j ∈ List.finRange w :=
  List.count_pos_iff.mp (by rw [lane_count]; decide)

theorem row_count (u : Site w) (n : Nat) :
    (row w n).count u = if u.1 = n then 1 else 0 := by
  obtain ⟨k,j⟩ := u
  by_cases h : k = n
  · subst k
    simpa [row,lane_count] using cntMap (fun x : Lane w => (n,x)) j (n,j) (by simp) (List.finRange w)
  · simp [row,h,List.count_eq_zero,Ne.symm h]

theorem near {u v : Site w} {i : Nat} (h : dest B u i = some v) :
    u.1 ≤ v.1 + 1 ∧ v.1 ≤ u.1 + 1 := by
  unfold dest at h
  cases he : ((dev B u).out i) <;> rw [he] at h <;> simp [land] at h
  case left => obtain ⟨_,h⟩ := h; subst v; simp <;> omega
  all_goals subst v; simp <;> omega

theorem pred_count {u v : Site w} {i : Nat} (h : dest B u i = some v) :
    (preds v).count u = 1 := by
  have hm := near h
  unfold preds
  split <;> simp only [List.count_append, row_count,List.count_nil] <;> (repeat' split) <;> omega

theorem inc_step (B : Board w) (W : List (Site w)) (u v : Site w) :
    incoming (net B) (count (u::W)) v =
      incoming (net B) (count W) v + (net B).mass u v (count W u) := by
  have aux (xs : List (Site w)) :
       fromSites (net B) (count (u::W)) v xs = fromSites (net B) (count W) v xs +
          xs.count u * (net B).mass u v (count W u) := by
    induction xs with
    | nil => simp [fromSites]
    | cons x xs ih =>
      by_cases he : u = x
      · subst x
        simp only [fromSites,ih,count,List.count_cons,BEq.rfl,if_true,sent,Nat.add_mul,Nat.one_mul]
        omega
      · simp [fromSites,ih,count,he,Ne.symm he,Nat.add_assoc]
  unfold incoming
  rw [aux]
  change _ + (preds v).count u * _ = _
  by_cases h : dest B u (count W u) = some v
  · rw [pred_count h,Nat.one_mul]
  · simp [net,h]

def initial (B : Board w) := (List.finRange w).flatMap fun j => List.replicate (B.start j) (0,j)

theorem initial_count (B : Board w) (v : Site w) : (initial B).count v = init B v := by
  have aux (l : List (Lane w)) :
      (l.flatMap fun j => List.replicate (B.start j) (0,j)).count v = l.count v.2 * init B v := by
    induction l with
    | nil => simp
    | cons a l ih =>
      rw [List.flatMap_cons,List.count_append, ih,List.count_cons,List.count_replicate,Nat.add_mul,Nat.add_comm]
      rcases v with ⟨n,b⟩
      by_cases h : a=b <;> by_cases k : n=0 <;> simp_all [init,Ne.symm]
  unfold initial
  rw [aux,lane_count,Nat.one_mul]

end Strip
