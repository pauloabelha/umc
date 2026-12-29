import Walk
import Discrepancy

/-! Short experiments. Work with a designated output b and a fixed start s.
    Instead of modelling a particular queue, allow all short edges at once.
    The equivalence they generate must stabilise in at most n steps. -/
namespace MarbleDiscrepancy.Machine
variable {Q A B : Type} (T : Machine Q A B) (s : Q) (b : B)

private def move (p q : Q) (z : Int) := z = 0 ∧ ∃ a, T.step p a = q

private theorem shortest (all : List Q) (covers : ∀ x, x ∈ all) (conn : T.Connected)
    (p q : Q) : ∃ w, T.finish p w = q ∧ w.length < all.length := by
  have make (u : List A) (x : Q) : Link T.move x (T.finish x u) 0 := by
    induction u generalizing x with
    | nil => exact Link.refl x
    | cons a w ih =>
      have h : T.move x (T.step x a) 0 := ⟨rfl,a,rfl⟩
      exact (Link.one h).trans (ih _)
  have zero {x y z l} (h : Walk T.move x y z l) : z = 0 := by
    induction h with
    | nil => rfl
    | cons a _ ih => rw [a.1, ih]; rfl
  have read {x y z l} (h : Walk T.move x y z l) :
      ∃ w, T.finish x w = y ∧ w.length = l.length := by
    induction h with
    | nil => exact ⟨[],rfl,rfl⟩
    | cons a _ ih =>
      obtain ⟨w,hw,len⟩ := ih
      obtain ⟨c,hc⟩ := a.2
      exact ⟨c::w,by simp [finish,hc,hw],by simp [len]⟩
  obtain ⟨u,rfl⟩ := conn p q
  obtain ⟨_,w⟩ := make u p
  obtain ⟨l,h,nd⟩ := w.trim all covers (fun _ _ _ a _ => zero a)
  obtain ⟨v,eq,len⟩ := read h
  have size := simple_size nd (ys := all) (fun x _ => covers x)
  exact ⟨v,eq,by simp at size; omega⟩

def gap (u v : List A) : Int := (T.output s b u : Int) - T.output s b v

/-- A labelled edge, backed by two actual histories from s. -/
def Pair (m : Nat) (p q : Q) (d : Int) := ∃ u v, List.Perm u v ∧
  T.finish s u = p ∧ T.finish s v = q ∧ T.gap s b u v = d ∧ u.length ≤ m

variable {T s b} {p q r : Q} {d e : Int} {m k n : Nat}

private theorem Pair.mono (h : T.Pair s b m p q d) (le : m ≤ k) :
    T.Pair s b k p q d := by
  obtain ⟨u,v,perm,hp,hq,eq,len⟩ := h
  exact ⟨u,v,perm,hp,hq,eq,Nat.le_trans len le⟩

private theorem Pair.symm (h : T.Pair s b m p q d) : T.Pair s b m q p (-d) := by
  obtain ⟨u,v,perm,hp,hq,rfl,len⟩ := h
  exact ⟨v,u,perm.symm,hq,hp,by unfold gap; omega,by rw [← perm.length_eq]; exact len⟩

private theorem Pair.extend (h : T.Pair s b m p q d) (w : List A) :
    T.Pair s b (m+w.length) (T.finish p w) (T.finish q w)
      (d + T.output p b w - T.output q b w) := by
  obtain ⟨u,v,perm,rfl,rfl,rfl,len⟩ := h
  exact ⟨u++w,v++w,perm.append_right w,by simp,by simp,
    by simp only [gap,output_append]; omega, by simp [len]⟩

/-- Splice comparisons at their common endpoint. The inserted return path
    contributes the same output in both histories. -/
private theorem Pair.join (a : T.Pair s b m p q d) (c : T.Pair s b k q r e)
    (back : ∃ w, T.finish q w = s ∧ w.length < n) :
    T.Pair s b (m+k+(n-1)) p r (d+e) := by
  classical
  obtain ⟨x,y,hxy,hx,hy,rfl,lx⟩ := a
  obtain ⟨u,v,huv,hu,hv,rfl,lu⟩ := c
  obtain ⟨w,hw,lw⟩ := back
  refine ⟨u++w++x,y++w++v,?_,by simp [hu,hw,hx],by simp [hy,hw,hv],?_,by simp; omega⟩
  · apply List.perm_iff_count.mpr
    intro t
    simp only [List.count_append,List.perm_iff_count.mp hxy t,List.perm_iff_count.mp huv t]
    omega
  · simp only [gap,output_append,finish_append,hu,hy,hw]
    omega

/-- The first edge needs no connector. Save one return for closing a cycle. -/
private theorem realise (home : ∀ x, ∃ w, T.finish x w = s ∧ w.length < n)
    {l : List Q} (w : Walk (T.Pair s b (2*n)) p q d l) (ne : l ≠ []) :
    T.Pair s b (l.length * (3*n-1) - (n-1)) p q d := by
  induction w with
  | nil => contradiction
  | @cons x y z i j xs h tail ih =>
    cases xs with
    | nil =>
      cases tail
      rw [Int.add_zero]
      exact h.mono (by simp; omega)
    | cons r rs =>
      apply (h.join (ih (by simp)) (home y)).mono
      rw [show (y::r::rs).length = (r::rs).length + 1 from rfl, Nat.succ_mul (r::rs).length (3*n-1)]
      have big := Nat.mul_le_mul_right (3*n-1) (show 1 ≤ (r::rs).length by simp)
      rw [Nat.one_mul] at big
      omega

variable (T s b)

/-- Level zero has no edges. Level i > 0 admits pairs of length at most n+i. -/
private def level (n i : Nat) (p q : Q) (d : Int) :=
  0 < i ∧ T.Pair s b (n+i) p q d

private theorem stable (all : List Q) (covers : ∀ x, x ∈ all) :
    ∃ i, i < all.length ∧ ∀ x y d, T.level s b all.length (i+1) x y d →
      ∃ e, Link (T.level s b all.length i) x y e := by
  let E := T.level s b all.length
  let R := fun i x y => ∃ d, Link (E i) x y d
  have eq (i) : Equivalence (R i) := by
    constructor
    · exact fun x => ⟨0,Link.refl x⟩
    · rintro x y ⟨d,h⟩
      exact ⟨-d,h.rev (fun _ _ _ a => ⟨a.1,a.2.symm⟩)⟩
    · rintro x y z ⟨d,h⟩ ⟨e,g⟩
      exact ⟨d+e,h.trans g⟩
  have grow (i x y) (h : R i x y) : R (i+1) x y := by
    obtain ⟨z,l,w⟩ := h
    induction w with
    | nil x => exact (eq _).refl x
    | cons a _ ih =>
      exact (eq _).trans ⟨_,Link.one (E := E (i+1)) ⟨Nat.succ_pos i,a.2.mono (by omega)⟩⟩ ih
  obtain ⟨i,lt,same⟩ := plateau s all covers R eq grow
  exact ⟨i,lt,fun x y d a => same x y ⟨d,Link.one a⟩⟩

private theorem largest {F : Q → Q → Int → Prop}
    (uniq : ∀ x y i j, F x y i → F x y j → i = j)
    (base : F s s 0) (all : List Q) (covers : ∀ x, x ∈ all) :
    ∃ p q d, F p q d ∧ ∀ x y i, F x y i → i ≤ d := by
  have over (xs : List (Q × Q)) :
      ∃ p q d, F p q d ∧ ∀ x y i, (x,y) ∈ xs → F x y i → i ≤ d := by
    induction xs with
    | nil => exact ⟨s,s,0,base,by simp⟩
    | cons a xs ih =>
      obtain ⟨p,q,d,h,bound⟩ := ih
      by_cases better : ∃ z, F a.1 a.2 z ∧ d < z
      · obtain ⟨z,ok,lt⟩ := better
        refine ⟨_,_,_,ok,?_⟩
        intro x y i mem w
        rcases List.mem_cons.mp mem with eq | mem
        · subst a
          exact Int.le_of_eq (uniq x y i z w ok)
        · exact Int.le_trans (bound x y i mem w) (Int.le_of_lt lt)
      · refine ⟨_,_,_,h,?_⟩
        intro x y i mem w
        rcases List.mem_cons.mp mem with eq | mem
        · subst a
          exact Int.le_of_not_gt (fun lt => better ⟨i,w,lt⟩)
        · exact bound x y i mem w
  obtain ⟨p,q,d,h,bound⟩ := over (all.flatMap fun x => all.map fun y => (x,y))
  exact ⟨p,q,d,h,fun x y i => bound x y i
    (List.mem_flatMap.mpr ⟨x,covers x,List.mem_map.mpr ⟨y,covers y,rfl⟩⟩)⟩

/-- Either a short returning comparison can be repeated for unbounded
    discrepancy, or some short comparison attains the global maximum. -/
theorem short_experiments (all : List Q) (covers : ∀ x, x ∈ all) (conn : T.Connected) :
    let m := all.length * (3*all.length-1)
    (∃ d, T.Pair s b m s s d ∧ d ≠ 0) ∨
    (∃ p q d, T.Pair s b m p q d ∧ ∀ u v, List.Perm u v → T.gap s b u v ≤ d) := by
  let n := all.length
  let m := n * (3*n-1)
  let E := T.Pair s b (2*n)
  have home := fun x => T.shortest all covers conn x s
  have pos : 0 < n := List.length_pos_of_mem (covers s)
  by_cases bad : ∃ z, T.Pair s b m s s z ∧ z ≠ 0
  · exact Or.inl bad
  right
  have zero : ∀ x z l, Walk E x x z l → l.length ≤ n → z = 0 := by
    intro x z l w le
    by_cases empty : l = []
    · subst l
      cases w
      rfl
    obtain ⟨u,hu,lu⟩ := home x
    have pair := (realise home w empty).extend u
    rw [hu, Int.add_sub_cancel] at pair
    have h := Nat.mul_le_mul_right (3*n-1) le
    have lower := Nat.mul_le_mul_right (3*n-1) (show 1 ≤ l.length from List.length_pos_iff.mpr empty)
    rw [Nat.one_mul] at lower
    exact Classical.byContradiction fun ne =>
      bad ⟨z,pair.mono (by change _ ≤ n * (3*n-1); unfold n at *; omega),ne⟩
  have uniq (x y : Q) (i j : Int) (h : Link E x y i) (k : Link E x y j) : i = j :=
    Link.unique all covers zero (fun _ _ _ a => a.symm) h k
  obtain ⟨i,lt,same⟩ := T.stable s b all covers
  let L := T.level s b n i
  have incl (x y z) (h : Link L x y z) : Link E x y z := by
    obtain ⟨l,w⟩ := h
    induction w with
    | nil => exact Link.refl _
    | cons a _ ih => exact (Link.one (E := E) (a.2.mono (by unfold n; omega))).trans ih
  have next (x y z) (h : T.Pair s b (n+(i+1)) x y z) : Link L x y z := by
    obtain ⟨e,he⟩ := same x y z ⟨Nat.succ_pos _,h⟩
    have eq := uniq x y z e (Link.one (h.mono (by unfold n; omega))) (incl _ _ _ he)
    exact eq.symm ▸ he
  have extend (x y z) (h : Link L x y z) (a : A) :
      Link L (T.step x a) (T.step y a) (z + T.emit x a b - T.emit y a b) := by
    apply Link.map (fun q => T.step q a) (fun q => (T.emit q a b : Int)) _ h
    intro p q d e
    apply next
    simpa [finish,output,Nat.add_assoc] using e.2.extend [a]
  have suffix (t : List A) (u v : List A)
      (a : Link L (T.finish s u) (T.finish s v) (T.gap s b u v)) :
      Link L (T.finish s (u++t)) (T.finish s (v++t)) (T.gap s b (u++t) (v++t)) := by
    induction t generalizing u v with
    | nil => simpa using a
    | cons c t ih =>
      have step := extend _ _ _ a c
      have eq : T.gap s b (u++[c]) (v++[c]) =
          T.gap s b u v + T.emit (T.finish s u) c b - T.emit (T.finish s v) c b := by
        simp only [gap, output_append, output]
        omega
      rw [← eq] at step
      have seen : Link L (T.finish s (u++[c])) (T.finish s (v++[c])) (T.gap s b (u++[c]) (v++[c])) := by
        rw [finish_append,finish_append]
        exact step
      simpa using ih _ _ seen
  have perm (u v : List A) (hp : u.Perm v) (w : List A) :
      Link L (T.finish s (w++u)) (T.finish s (w++v)) (T.gap s b (w++u) (w++v)) := by
    induction hp generalizing w with
    | nil => simp [gap]; exact Link.refl _
    | cons a _ ih => simpa using ih (w++[a])
    | swap a c t =>
      obtain ⟨r,hr,lr⟩ := T.shortest all covers conn s (T.finish s w)
      have start : Link L (T.finish s (w++[c,a])) (T.finish s (w++[a,c]))
          (T.gap s b (w++[c,a]) (w++[a,c])) := by
        apply next
        refine ⟨r++[c,a],r++[a,c],(List.Perm.swap a c []).append_left r,
          by simp [hr],by simp [hr],?_,by simp; unfold n; omega⟩
        simp only [gap,output_append,hr]
        omega
      simpa using suffix t _ _ start
    | @trans a c e _ _ h k =>
      have j := (h w).trans (k w)
      rw [show T.gap s b (w++a) (w++e) =
        T.gap s b (w++a) (w++c) + T.gap s b (w++c) (w++e) by unfold gap; omega]
      exact j
  obtain ⟨x,y,z,h,upper⟩ := largest s uniq (Link.refl s) all covers
  refine ⟨x,y,z,?_,fun u v a => upper _ _ _ (incl _ _ _ (by simpa using perm u v a []))⟩
  obtain ⟨_,h⟩ := h
  obtain ⟨l,w,nd⟩ := h.trim all covers zero
  by_cases empty : l = []
  · subst l
    cases w
    obtain ⟨u,hu,lu⟩ := T.shortest all covers conn s x
    have big := Nat.mul_le_mul_left n (show 1 ≤ 3*n-1 by omega)
    rw [Nat.mul_one] at big
    exact ⟨u,u,.refl _,hu,hu,by simp [gap],by change _ ≤ n*(3*n-1); unfold n at *; omega⟩
  have size := simple_size nd (ys := all) (fun x _ => covers x)
  apply (realise home w empty).mono
  exact Nat.le_trans (Nat.sub_le _ _) (Nat.mul_le_mul_right _ (by simp at size; omega))

#print axioms short_experiments
end MarbleDiscrepancy.Machine
