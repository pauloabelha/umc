import Std

/-! A comparison has a signed weight. This file gives the two finite-graph
    facts used in the short experiment proof. A walk records its successive
    destinations, so its length is exactly the number of edges. -/
namespace MarbleDiscrepancy
variable {Q : Type} {E : Q → Q → Int → Prop} {p q r : Q} {d e : Int} {xs ys : List Q}

theorem simple_size (nd : xs.Nodup) (sub : ∀ x ∈ xs, x ∈ ys) :
    xs.length ≤ ys.length := by
  classical
  induction xs generalizing ys with
  | nil => simp
  | cons x l ih =>
    have mem := sub x (by simp)
    obtain ⟨fresh,tail⟩ := List.nodup_cons.mp nd
    have le := ih (ys := ys.erase x) tail (fun y h =>
      (List.mem_erase_of_ne (show y ≠ x from fun eq => fresh (eq ▸ h))).mpr (sub y (by simp [h])))
    rw [List.length_erase_of_mem mem] at le
    have := List.length_pos_of_mem mem
    simp
    omega

inductive Walk (E : Q → Q → Int → Prop) : Q → Q → Int → List Q → Prop
  | nil (p) : Walk E p p 0 []
  | cons {p q r d e xs} : E p q d → Walk E q r e xs → Walk E p r (d+e) (q::xs)

theorem Walk.append (u : Walk E p q d xs) (v : Walk E q r e ys) :
    Walk E p r (d+e) (xs++ys) := by
  induction u with
  | nil => simpa using v
  | cons a _ ih => rw [Int.add_assoc]; exact .cons a (ih v)

private theorem Walk.splitAt (w : Walk E q r d xs) (hit : p ∈ q :: xs) :
    ∃ u v i j, Walk E q p i u ∧ Walk E p r j v ∧ d = i+j ∧ xs = u++v ∧ ∃ pre, q::xs = pre ++ p::v := by
  induction w with
  | nil q =>
    simp at hit
    subst p
    exact ⟨[],[],0,0,.nil _,.nil _,rfl,rfl,[],rfl⟩
  | @cons a b c i j l h w ih =>
    rcases List.mem_cons.mp hit with eq | mem
    · subst p
      exact ⟨[],_,0,_,.nil _,.cons h w,by simp,rfl,[],rfl⟩
    obtain ⟨u,v,k,m,first,last,add,join,pre,hpre⟩ := ih mem
    exact ⟨b::u,v,i+k,m,.cons h first,last,by omega,by simp [join],a::pre,by simp only [List.cons_append, hpre]⟩

/-- If every short cycle has zero weight, a walk can be replaced by a
    simple path of the same weight. Erase the first loop after reducing
    the tail. This also covers a loop visiting every state. -/
theorem Walk.trim (all : List Q) (covers : ∀ x, x ∈ all)
    (zero : ∀ x z l, Walk E x x z l → l.length ≤ all.length → z = 0)
    (w : Walk E p r d xs) : ∃ ys, Walk E p r d ys ∧ (p::ys).Nodup := by
  induction w with
  | nil => exact ⟨[], .nil _, by simp⟩
  | @cons p q r i j _ h _ ih =>
    obtain ⟨l,path,nd⟩ := ih
    by_cases hit : p ∈ q :: l
    · obtain ⟨u,v,k,m,first,last,add,join,pre,hpre⟩ := path.splitAt hit
      have size := simple_size nd (ys := all) (fun x _ => covers x)
      have z := zero p (i+k) (q::u) (.cons h first) (by simp [join] at size; simp; omega)
      have eq : i+j = m := by omega
      rw [eq]
      refine ⟨v,last,?_⟩
      rw [hpre] at nd
      exact (List.pairwise_append.mp nd).2.1
    · exact ⟨q::l, .cons h path, List.nodup_cons.mpr ⟨hit,nd⟩⟩

/-- A growing sequence of equivalences on n elements has two consecutive
    equal terms by step n. Every strict step discards a representative. -/
theorem plateau (s : Q) (all : List Q) (covers : ∀ x, x ∈ all)
    (R : Nat → Q → Q → Prop) (equiv : ∀ i, Equivalence (R i))
    (grow : ∀ i x y, R i x y → R (i+1) x y) :
    ∃ i, i < all.length ∧ ∀ x y, R (i+1) x y → R i x y := by
  classical
  apply Classical.byContradiction
  intro none
  have reps : ∀ i, i ≤ all.length → ∃ L : List Q, L.length + i ≤ all.length ∧
      ∀ x, ∃ y ∈ L, R i x y := by
    intro i
    induction i with
    | zero => exact fun _ => ⟨all,by simp,fun x => ⟨x,covers x,(equiv _).refl x⟩⟩
    | succ i ih =>
      intro le
      obtain ⟨l,len,rep⟩ := ih (by omega)
      have diff : ∃ x y, R (i+1) x y ∧ ¬ R i x y := by
        apply Classical.byContradiction
        intro h
        exact none ⟨i,le,fun x y hxy => Classical.byContradiction (fun neg => h ⟨x,y,hxy,neg⟩)⟩
      obtain ⟨x,y,xy,ne⟩ := diff
      obtain ⟨a,ha,xa⟩ := rep x
      obtain ⟨b,hb,yb⟩ := rep y
      have ba : b ≠ a := by
        intro eq
        subst b
        exact ne ((equiv i).trans xa ((equiv i).symm yb))
      have ab := (equiv _).trans ((equiv _).symm (grow i x a xa))
        ((equiv _).trans xy (grow i y b yb))
      refine ⟨l.erase a,by rw [List.length_erase_of_mem ha]; have := List.length_pos_of_mem ha; omega,?_⟩
      intro z
      obtain ⟨c,hc,zc⟩ := rep z
      by_cases ca : c = a
      · subst c
        exact ⟨b,(List.mem_erase_of_ne ba).mpr hb,(equiv _).trans (grow i z a zc) ab⟩
      · exact ⟨c,(List.mem_erase_of_ne ca).mpr hc,grow i _ _ zc⟩
  obtain ⟨l,len,rep⟩ := reps all.length (Nat.le_refl _)
  obtain ⟨x,hx,_⟩ := rep s
  have := List.length_pos_of_mem hx
  omega
end MarbleDiscrepancy

namespace MarbleDiscrepancy
variable {Q : Type} {E F : Q → Q → Int → Prop} {p q r : Q} {d e : Int}

def Link (E : Q → Q → Int → Prop) (p q : Q) (d : Int) := ∃ l, Walk E p q d l

theorem Link.refl (p : Q) : Link E p p 0 := ⟨[],.nil p⟩

theorem Link.one (a : E p q d) : Link E p q d :=
  ⟨[q],by simpa using Walk.cons a (Walk.nil q)⟩

theorem Link.trans (u : Link E p q d) (v : Link E q r e) : Link E p r (d+e) := by
  obtain ⟨_,h⟩ := u
  obtain ⟨_,k⟩ := v
  exact ⟨_,h.append k⟩

theorem Link.rev (sym : ∀ x y z, E x y z → E y x (-z)) (u : Link E p q d) :
    Link E q p (-d) := by
  obtain ⟨_,w⟩ := u
  induction w with
  | nil => simpa using (Link.refl (E := E) _)
  | cons a _ ih =>
    rw [Int.neg_add, Int.add_comm]
    exact ih.trans (Link.one (sym _ _ _ a))

theorem Link.map (f : Q → Q) (cost : Q → Int)
    (ext : ∀ x y z, E x y z → Link F (f x) (f y) (z + cost x - cost y))
    (u : Link E p q d) : Link F (f p) (f q) (d + cost p - cost q) := by
  obtain ⟨_,w⟩ := u
  induction w with
  | nil x => simpa using Link.refl (E := F) (f x)
  | @cons x y v i j _ h _ ih =>
    have := (ext _ _ _ h).trans ih
    rw [show i+j+cost x-cost v = i+cost x-cost y+(j+cost y-cost v) by omega]
    exact this

theorem Link.unique (all : List Q) (covers : ∀ x, x ∈ all)
    (zero : ∀ x z l, Walk E x x z l → l.length ≤ all.length → z = 0)
    (sym : ∀ x y z, E x y z → E y x (-z))
    (u : Link E p q d) (v : Link E p q e) : d = e := by
  obtain ⟨_,w⟩ := u.trans (v.rev sym)
  obtain ⟨l,h,nd⟩ := w.trim all covers zero
  have size := simple_size nd (ys := all) (fun x _ => covers x)
  have := zero _ _ _ h (by simp at size; omega)
  omega
end MarbleDiscrepancy
