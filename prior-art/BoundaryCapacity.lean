import SelectiveOperational

/-!
# Capacity of a boundary inside a bounded reset

A configuration includes all the state relevant to the next primitive step.
Counts are of distinct configurations, not of transcripts or input strings.
The space may be infinite. A finite covering list automatically bounds the
length of every list of distinct examples, even on types with no computable
equality. Only predecessors reachable during an admitted call need be counted.
-/

namespace PriorArt.BoundaryCapacity
open Common
variable {S : Type}

/-- A call may start in any of the designated full configurations. -/
def OnRoute (step : Step S) (start : S → Prop) (x : S) : Prop :=
  ∃ s n, start s ∧ run step n s = some x

/-- Include every nonfinal positive prefix. Boundary restrictions can only
    remove elements. Requiring a live next step excludes the completed call. -/
def Interrupted (step : Step S) (start : S → Prop) (x : S) : Prop :=
  (∃ s n, start s ∧ 0 < n ∧ run step n s = some x) ∧ step x ≠ none

/-- No out-degree restriction on the reversed relation outside the call region. -/
def BoundedPred (step : Step S) (start : S → Prop) (b : Nat) : Prop :=
  ∀ y, ∃ ps : List S, ps.length ≤ b ∧
      ∀ x, OnRoute step start x → step x = some y → x ∈ ps

def Resets (step : Step S) (start : S → Prop) (ends : List S) (h : Nat) : Prop :=
  ∀ s, start s → ∃ n z, n ≤ h ∧ z ∈ ends ∧ run step n s = some z ∧ step z = none

/-- sum b^1 + ... + b^m, excluding the reset level itself. -/
def volume (b : Nat) : Nat → Nat
  | 0 => 0
  | m+1 => volume b m + b^(m+1)

@[simp] theorem volume_one (m : Nat) : volume 1 m = m := by
  induction m with
  | zero => rfl
  | succ m ih => simp [volume,ih]

theorem volume_sum (b m : Nat) :
    volume b m = ((List.range m).map (fun i => b^(i+1))).sum := by
  induction m with
  | zero => rfl
  | succ m ih =>
    have add (xs : List Nat) (a : Nat) : (xs ++ [a]).sum = xs.sum + a := by
      induction xs with
      | nil => simp
      | cons _ _ rec => simp [rec,Nat.add_assoc]
    rw [volume,ih,List.range_succ,List.map_append,List.map_singleton,add]

private theorem count_subset (xs ys : List S) (distinct : xs.Nodup)
    (sub : ∀ x ∈ xs, x ∈ ys) : xs.length ≤ ys.length := by
  classical
  induction xs generalizing ys with
  | nil => simp
  | cons x xs ih =>
    obtain ⟨fresh,tail⟩ := List.nodup_cons.mp distinct
    have mem := sub x (by simp)
    have bound : xs.length ≤ (ys.erase x).length := by
      apply ih _ tail
      intro a ha
      have ne : a ≠ x := by intro eq; subst a; exact fresh ha
      exact (List.mem_erase_of_ne ne).mpr (sub a (List.mem_cons_of_mem _ ha))
    rw [List.length_erase_of_mem mem] at bound
    have pos := List.length_pos_of_mem mem
    rw [List.length_cons]
    omega

private theorem many_bound {T : Type} (fn : S → List T) (bound : Nat)
    (one : ∀ s, (fn s).length ≤ bound) (xs : List S) :
    (xs.flatMap fn).length ≤ xs.length * bound := by
  induction xs with
  | nil => simp
  | cons a xs ih =>
    rw [List.flatMap_cons,List.length_append,List.length_cons,Nat.succ_mul]
    have := one a
    omega

variable {f : Step S} {A : S → Prop} {h b : Nat} {ends : List S}

theorem onRoute_run {x y : S} {n : Nat} (fromX : OnRoute f A x)
    (toY : run f n x = some y) : OnRoute f A y := by
  obtain ⟨s,i,adm,r⟩ := fromX
  exact ⟨s,i+n,adm,by rw [run_append,r]; exact toY⟩

/-- A completed run fixes the remaining length of any genuine stop. -/
theorem residual (reset : Resets f A ends h) {x : S} (stop : Interrupted f A x) :
    OnRoute f A x ∧ ∃ d z, 0 < d ∧ d ≤ h-1 ∧ z ∈ ends ∧ run f d x = some z := by
  obtain ⟨⟨s,i,adm,pos,part⟩,live⟩ := stop
  obtain ⟨n,z,cap,mem,whole,terminal⟩ := reset s adm
  have lt : i < n := by
    apply Classical.byContradiction; intro bad
    obtain ⟨k,rfl⟩ := Nat.exists_eq_add_of_le (Nat.le_of_not_gt bad)
    rw [run_append,whole] at part
    cases k with
    | zero =>
      have eq : z = x := Option.some.inj part
      exact live (eq ▸ terminal)
    | succ k =>
      change run f (k+1) z = some x at part
      simp [run,terminal] at part
  refine ⟨⟨s,i,adm,part⟩,n-i,z,by omega,by omega,mem,?_⟩
  rw [show n = i + (n-i) by omega, run_append, part] at whole
  exact whole

private theorem one_step_back {x z : S} {n : Nat} (p : run f (n+1) x = some z) :
    ∃ y, f x = some y ∧ run f n y = some z := by
  cases e : f x with
  | none => simp [run,e] at p
  | some y => exact ⟨y,rfl,by simpa [run,e] using p⟩

/-- Cover the depth-n shell in the reverse graph. -/
theorem exact_cover (pred : BoundedPred f A b) (ends : List S) (n : Nat) :
    ∃ xs : List S, xs.length ≤ ends.length * b^n ∧
      ∀ x, OnRoute f A x → ∀ z ∈ ends, run f n x = some z → x ∈ xs := by
  induction n with
  | zero =>
    refine ⟨ends,by simp,?_⟩
    intro x _ z mem p
    exact (Option.some.inj p).symm ▸ mem
  | succ n ih =>
    obtain ⟨ys,cap,covered⟩ := ih
    let inv := fun y => Classical.choose (pred y)
    have spec (y : S) := Classical.choose_spec (pred y)
    refine ⟨ys.flatMap inv,?_,?_⟩
    · rw [Nat.pow_succ,← Nat.mul_assoc]
      exact Nat.le_trans (many_bound inv b (fun y => (spec y).1) ys) (Nat.mul_le_mul_right b cap)
    · intro x route z mem r
      obtain ⟨y,edge,tail⟩ := one_step_back r
      have yr := onRoute_run route (n := 1) (y := y) (by simp [run,edge])
      exact List.mem_flatMap.mpr ⟨y,covered y yr z mem tail,(spec y).2 x route edge⟩

theorem ball_cover (pred : BoundedPred f A b) (ends : List S) (m : Nat) :
    ∃ xs : List S, xs.length ≤ ends.length * volume b m ∧
      ∀ x, OnRoute f A x → ∀ d, 0 < d → d ≤ m →
        ∀ z ∈ ends, run f d x = some z → x ∈ xs := by
  induction m with
  | zero => exact ⟨[],by simp,fun _ _ _ hd hm => by omega⟩
  | succ m ih =>
    obtain ⟨ys,cap,covered⟩ := ih
    obtain ⟨ws,last,level⟩ := exact_cover pred ends (m+1)
    refine ⟨ys ++ ws,?_,?_⟩
    · rw [List.length_append,volume,Nat.mul_add]
      exact Nat.add_le_add cap last
    · intro x route d pos le z mem r
      apply List.mem_append.mpr
      by_cases small : d ≤ m
      · exact Or.inl (covered x route d pos small z mem r)
      · have eq : d = m+1 := by omega
        subst d
        exact Or.inr (level x route z mem r)

theorem interruption_cover (reset : Resets f A ends h) (pred : BoundedPred f A b) :
    ∃ xs : List S, xs.length ≤ ends.length * volume b (h-1) ∧
      ∀ x, Interrupted f A x → x ∈ xs := by
  obtain ⟨xs,cap,cov⟩ := ball_cover pred ends (h-1)
  refine ⟨xs,cap,?_⟩
  intro x stop
  obtain ⟨route,d,z,pos,le,mem,r⟩ := residual reset stop
  exact cov x route d pos le z mem r

theorem interruption_bound (reset : Resets f A ends h) (pred : BoundedPred f A b)
    (xs : List S) (distinct : xs.Nodup) (stop : ∀ x ∈ xs, Interrupted f A x) :
    xs.length ≤ ends.length * volume b (h-1) := by
  obtain ⟨ys,cap,cov⟩ := interruption_cover reset pred
  exact Nat.le_trans (count_subset xs ys distinct (fun x hx => cov x (stop x hx))) cap

theorem single_reset_bound {z : S} (reset : Resets f A [z] h) (pred : BoundedPred f A b)
    (xs : List S) (distinct : xs.Nodup) (stop : ∀ x ∈ xs, Interrupted f A x) :
    xs.length ≤ volume b (h-1) := by
  simpa using interruption_bound reset pred xs distinct stop

theorem injective_bound {z : S} (reset : Resets f A [z] h)
    (inj : ∀ x y t, OnRoute f A x → OnRoute f A y → f x = some t → f y = some t → x = y)
    (xs : List S) (distinct : xs.Nodup) (stop : ∀ x ∈ xs, Interrupted f A x) :
    xs.length ≤ h-1 := by
  have pred : BoundedPred f A 1 := by
    intro t
    by_cases yes : ∃ x, OnRoute f A x ∧ f x = some t
    · obtain ⟨x,r,e⟩ := yes
      exact ⟨[x],by simp,fun y ry ey => by simp [inj y x t ry r ey e]⟩
    · exact ⟨[],by simp,fun y ry ey => (yes ⟨y,ry,ey⟩).elim⟩
  simpa using single_reset_bound reset pred xs distinct stop

theorem stop_of_positive {s x : S} {n : Nat} (reset : Resets f A ends h)
    (adm : A s) (pos : 0 < n) (path : run f n s = some x) (away : x ∉ ends) :
    Interrupted f A x := by
  refine ⟨⟨s,n,adm,pos,path⟩,?_⟩
  intro dead
  obtain ⟨i,z,_,mem,r,halt⟩ := reset s adm
  rcases Nat.le_total n i with le|le
  · obtain ⟨k,rfl⟩ := Nat.exists_eq_add_of_le le
    rw [run_append,path] at r
    cases k with
    | zero => exact away ((Option.some.inj r).symm ▸ mem)
    | succ k =>
      change run f (k+1) x = some z at r
      simp [run,dead] at r
  · obtain ⟨k,rfl⟩ := Nat.exists_eq_add_of_le le
    rw [run_append,r] at path
    cases k with
    | zero => exact away ((Option.some.inj path) ▸ mem)
    | succ k =>
      change run f (k+1) z = some x at path
      simp [run,halt] at path

section NetworkBound
open Network BoundaryWrapper SelectiveInsulation SelectiveOperational
variable {Site I O E P : Type} [DecidableEq Site] [DecidableEq P]
variable (c : Circuit Site I O E S) (entry : P → Site × I) (admit : (Site → S) → Prop)

/-- The designated full starts include a public input and an admitted store.
    Admissibility can restrict the theorem to a well-formed invariant. -/
def PublicStart (x : Config Site I E S) : Prop :=
  ∃ p s, admit s ∧ x = DirectedWiring.entryState entry p s

/-- Count actual feedback stops on the wrapped circuit by their original
    inlet and retained store. The selected identity on entry costs nothing
    in the bound, which refers to the original microstep budget. -/
def WrappedStop (W : P → Bool) (aux : P → S) (x : Config Site I E S) : Prop :=
  ∃ (p q : P) (s t : Site → S), admit s ∧
    moved (wrap c entry) (selectedEntry W entry) (liftStore s aux)
      (.inl p,.inl q) (liftStore t aux) ∧
    x = DirectedWiring.entryState entry q t

theorem wrapped_bound (inject : Function.Injective entry) (W : P → Bool) (aux : P → S)
    (z : E) (store : Site → S)
    (reset : Resets (advance c) (PublicStart entry admit) [⟨.exit z,store⟩] h)
    (pred : BoundedPred (advance c) (PublicStart entry admit) b)
    (xs : List (Config Site I E S)) (distinct : xs.Nodup)
    (stop : ∀ x ∈ xs, WrappedStop c entry admit W aux x) :
    xs.length ≤ volume b (h-1) := by
  apply single_reset_bound reset pred xs distinct
  intro x mem
  obtain ⟨p,q,s,t,adm,mv,rfl⟩ := stop x mem
  obtain ⟨⟨n,pos,r⟩,_⟩ := (selected_moved_iff c entry inject W s t aux _).mp mv
  apply stop_of_positive reset (s := DirectedWiring.entryState entry p s) ⟨p,s,adm,rfl⟩ pos r
  simp [publicPos]

end NetworkBound

#print axioms interruption_cover
#print axioms single_reset_bound
#print axioms injective_bound
#print axioms wrapped_bound

/-- No chosen configuration occurs later in the same uninterrupted trace
    as another chosen configuration. A visit to the same state counts too. -/
def Antichain (step : Step S) (xs : List S) : Prop :=
  ∀ x ∈ xs, ∀ y ∈ xs, ∀ n, 0 < n → run step n x ≠ some y

/-- Give a selected state all its possible remaining padding indices. -/
private def credit (x : S) (k : Nat) : List (S × Nat) :=
  (List.range k).map (fun i => (x,i))

private theorem credit_nodup (x : S) (k : Nat) : (credit x k).Nodup := by
  apply List.pairwise_map.mpr
  apply List.Pairwise.imp _ List.nodup_range
  intro a b ne e
  exact ne (congrArg Prod.snd e)

private theorem credit_distinct (xs : List S) (wt : S → Nat) (distinct : xs.Nodup) :
    (xs.flatMap (fun x => credit x (wt x))).Nodup := by
  induction xs with
  | nil => simp
  | cons x xs ih =>
    obtain ⟨fresh,tail⟩ := List.nodup_cons.mp distinct
    rw [List.flatMap_cons]
    refine List.nodup_append.mpr ⟨credit_nodup _ _,ih tail,?_⟩
    intro p pm q qm eq
    obtain ⟨a,_,rfl⟩ := List.mem_map.mp pm
    obtain ⟨y,mem,has⟩ := List.mem_flatMap.mp qm
    obtain ⟨j,_,rfl⟩ := List.mem_map.mp has
    have e : x = y := congrArg Prod.fst eq
    exact fresh (e.symm ▸ mem)

private theorem credit_total (xs : List S) (wt : S → Nat) :
    (xs.flatMap (fun x => credit x (wt x))).length = (xs.map wt).sum := by
  induction xs with
  | nil => simp
  | cons x xs ih =>
    rw [List.flatMap_cons,List.length_append,ih,List.map_cons,List.sum_cons]
    simp [credit]

/-- Explore backwards from y. Upon reaching a marked vertex, spend
    the entire residual budget there and do not explore its parents. -/
private theorem charged_cover (pred : BoundedPred f A b) {xs : List S}
    (anti : Antichain f xs) (m : Nat) (y : S) :
    ∃ ls : List (S × Nat), ls.length ≤ b^m ∧
      ∀ x ∈ xs, OnRoute f A x → ∀ d, d ≤ m → run f d x = some y →
        ∀ i, i < b^(m-d) → (x,i) ∈ ls := by
  induction m generalizing y with
  | zero =>
    refine ⟨credit y 1,by simp [credit],?_⟩
    intro x _ _ d cap p i hi
    have eq : d = 0 := by omega
    subst d
    have e : x = y := Option.some.inj p
    subst y
    simp at hi
    exact List.mem_map_of_mem (List.mem_range.mpr (show i < 1 by omega))
  | succ m ih =>
    by_cases chosen : y ∈ xs
    · refine ⟨credit y (b^(m+1)),by simp [credit],?_⟩
      intro x member _ d _ p i hi
      have eq : d = 0 := by
        cases d with
        | zero => rfl
        | succ d => exact (anti x member y chosen _ (by omega) p).elim
      subst d
      have e : x = y := Option.some.inj p
      subst y
      exact List.mem_map_of_mem (List.mem_range.mpr hi)
    · obtain ⟨ps,small,all⟩ := pred y
      let branch := fun a => Classical.choose (ih a)
      have spec (a : S) := Classical.choose_spec (ih a)
      refine ⟨ps.flatMap branch,?_,?_⟩
      · rw [Nat.pow_succ,Nat.mul_comm]
        exact Nat.le_trans (many_bound branch (b^m) (fun a => (spec a).1) ps)
          (Nat.mul_le_mul_right _ small)
      intro x member route d cap p i hi
      cases d with
      | zero =>
        have e : x = y := Option.some.inj p
        exact (chosen (e ▸ member)).elim
      | succ d =>
        rw [run_append] at p
        cases r : run f d x with
        | none => simp [r] at p
        | some t =>
          have edge : f t = some y := by simpa [r,run] using p
          refine List.mem_flatMap.mpr ⟨t,all t (onRoute_run route r) edge,?_⟩
          exact (spec t).2 x member route d (by omega) r i (by simpa using hi)

/-- An integer form of Kraft's bound, with no division or positivity
    assumption on b. For b ≥ 1 divide by b^m to obtain Σ b^(-d(x)) ≤ 1.
    The depth d(x) is actual remaining time to the common terminal. -/
theorem kraft (pred : BoundedPred f A b) (xs : List S) (distinct : xs.Nodup)
    (anti : Antichain f xs) (z : S) (m : Nat) (d : S → Nat)
    (reaches : ∀ x ∈ xs, OnRoute f A x ∧ d x ≤ m ∧ run f (d x) x = some z) :
    (xs.map (fun x => b^(m - d x))).sum ≤ b^m := by
  obtain ⟨ls,cap,cover⟩ := charged_cover pred anti m z
  rw [← credit_total]
  apply Nat.le_trans _ cap
  apply count_subset _ _ (credit_distinct xs _ distinct)
  intro p hp
  obtain ⟨x,mem,hit⟩ := List.mem_flatMap.mp hp
  obtain ⟨i,hi,rfl⟩ := List.mem_map.mp hit
  obtain ⟨route,bound,endRun⟩ := reaches x mem
  exact cover x mem route (d x) bound endRun i (List.mem_range.mp hi)

/-- In a bounded reset the depth witnesses for every antichain of
    interrupted calls exist, and their whole weighted sum is bounded. -/
theorem interruption_kraft {z : S} (reset : Resets f A [z] h)
    (pred : BoundedPred f A b) (xs : List S) (distinct : xs.Nodup)
    (stop : ∀ x ∈ xs, Interrupted f A x) (anti : Antichain f xs) :
    ∃ d : S → Nat,
      (∀ x ∈ xs, 0 < d x ∧ d x ≤ h-1 ∧ run f (d x) x = some z) ∧
      (xs.map (fun x => b^(h-1-d x))).sum ≤ b^(h-1) := by
  classical
  have depth (x : S) (mem : x ∈ xs) :
      ∃ i, 0 < i ∧ i ≤ h-1 ∧ run f i x = some z := by
    obtain ⟨_,i,t,pos,cap,mt,p⟩ := residual reset (stop x mem)
    have eq : t = z := by simpa using mt
    exact ⟨i,pos,cap,eq ▸ p⟩
  let d := fun x => if mem : x ∈ xs then Classical.choose (depth x mem) else 0
  have ok (x : S) (mem : x ∈ xs) :
      0 < d x ∧ d x ≤ h-1 ∧ run f (d x) x = some z := by
    unfold d
    rw [dif_pos mem]
    exact Classical.choose_spec (depth x mem)
  exact ⟨d,ok,kraft pred xs distinct anti z (h-1) d
    (fun x mem => ⟨(residual reset (stop x mem)).1,(ok x mem).2⟩)⟩

#print axioms interruption_kraft
end PriorArt.BoundaryCapacity
