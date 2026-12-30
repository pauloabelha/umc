import Inventory
import Escape
namespace Strip
open BatchCuts
variable {w : Nat} {B : Board w} {W z : List (Site w)}

def pick (B : Board w) (W : List (Site w)) :=
  (bags B W).find? fun v => decide ((dev B v).load ≤ (bags B W).count v)

theorem picked (r : Legal (net B) (init B) W) {u : Site w} (e : pick B W = some u) :
    Legal (net B) (init B) (u :: W) :=
  .fire r ((enable_iff (good r) u).mpr (of_decide_eq_true (List.find?_some (p:= fun v => decide ((dev B v).load ≤ (bags B W).count v)) e)))

theorem settled (r : Legal (net B) (init B) W) (e : pick B W = none) :
    Quiet (net B) (init B) (count W) := by
  intro v hv
  have h := (enable_iff (good r) v).mp hv
  exact (List.find?_eq_none.mp e v (List.count_pos_iff.mp
    (Nat.lt_of_lt_of_le (Nat.succ_pos _) h))) (decide_eq_true h)

theorem empty_quiet (r : Legal (net B) (init B) z) (h : bags B z = []) :
    Quiet (net B) (init B) (count z) := by
  apply settled r
  simp [pick,h]

/-- Finite complete absorption under some legal ordering. -/
def Absorbs (B : Board w) := ∃ Z, Legal (net B) (init B) Z ∧ bags B Z = []

theorem same_end (r : Legal (net B) (init B) W)
    (q : Quiet (net B) (init B) (count W)) (a : Absorbs B) : bags B W = [] := by
  obtain ⟨Z,l,h⟩ := a
  have eq : count W = count Z := funext fun v => Nat.le_antisymm
    (least_action (fun _ => Nat.le_refl _) r (empty_quiet l h) v)
    (least_action (fun _ => Nat.le_refl _) l q v)
  by_cases f : bags B W = []
  · exact f
  obtain ⟨u,hu⟩ := List.exists_mem_of_ne_nil _ f
  have gt := List.count_pos_iff.mpr hu
  have hw := good r u
  have hz := good l u
  rw [eq] at hw
  rw [h,List.count_nil] at hz
  omega

private theorem cntMem {A : Type} [DecidableEq A] {l : List A} {v : A} : 0 < count l v ↔ v ∈ l := List.count_pos_iff

theorem dead_safe (r : Legal (net B) (init B) W) (a : Absorbs B) :
    W.any (dead B) = false := by
  obtain ⟨Z,l,h⟩ := a
  have b := least_action (fun v => Nat.le_refl (init B v)) r (empty_quiet l h)
  apply Bool.eq_false_iff.mpr
  intro e
  obtain ⟨u,hu,d⟩ := List.any_eq_true.mp e
  have mem : u ∈ Z := cntMem.mp (Nat.lt_of_lt_of_le (cntMem.mpr hu) (b u))
  obtain ⟨v,pos,_⟩ := marked l ⟨u,mem,d⟩
  simp [h] at pos

def stopNow (B : Board w) (W : List (Site w)) : Bool :=
  (pick B W).isNone || W.any (dead B) || escape B W

theorem correct_stop (r : Legal (net B) (init B) W) (endNow : stopNow B W = true) :
    (bags B W).isEmpty = true ↔ Absorbs B := by
  rw [List.isEmpty_iff]
  refine ⟨fun e => ⟨W,r,e⟩,fun a => ?_⟩
  have d := dead_safe r a
  obtain ⟨Z,l,h⟩ := a
  have f := escape_sound r (empty_quiet l h)
  have p : pick B W = none := by simpa [stopNow,d,f] using endNow
  exact same_end r (settled r p) ⟨Z,l,h⟩

def advance (B : Board w) (W : List (Site w)) :=
  match pick B W with
  | none => W
  | some u => u::W

def history (B : Board w) : Nat → List (Site w)
  | 0 => []
  | t+1 => advance B (history B t)

theorem legal_hist (B : Board w) (t : Nat) :
    Legal (net B) (init B) (history B t) := by
  induction t with
  | zero => exact .nil
  | succ t ih =>
    rw [history,advance]
    cases e : pick B (history B t) with
    | none => exact ih
    | some u => exact picked ih e

theorem grow_hist (B : Board w) (s t : Nat) (le : s ≤ t) (v : Site w) :
    count (history B s) v ≤ count (history B t) v := by
  induction le with
  | refl => exact Nat.le_refl _
  | @step n h ih =>
    apply Nat.le_trans ih
    rw [history,advance]
    cases pick B (history B n) <;> simp [count,List.count_cons]

theorem stops (B : Board w) : ∃ t, stopNow B (history B t) = true := by
  apply Classical.byContradiction
  intro ne
  have go (t : Nat) : stopNow B (history B t) = false :=
    Bool.eq_false_iff.mpr (fun e => ne ⟨t,e⟩)
  have long (t : Nat) : (history B t).length = t := by
    induction t with
    | zero => rfl
    | succ t ih =>
      have h := go t
      rw [history,advance]
      cases e : pick B (history B t) with
      | none => simp [stopNow,e] at h
      | some u => simp [ih]
  have bounds (v : Site w) : ∃ m, ∀ t, count (history B t) v ≤ m := by
    apply Classical.byContradiction
    intro h
    have big (m : Nat) : ∃ t, m < count (history B t) v := by
      apply Classical.byContradiction
      intro h'
      exact h ⟨m, fun t => Nat.le_of_not_gt (fun lt => h' ⟨t,lt⟩)⟩
    have d : dead B v = true := by
      apply recurrent (history B) (initial B).length _ _ v big
      · intro t u
        have z := good (legal_hist B t) u
        have b := stock (legal_hist B t) u
        have c : (bags B (history B t)).count u ≤ (bags B (history B t)).length := List.count_le_length
        omega
      · intro t u
        have b := stock (legal_hist B t) u
        omega
    obtain ⟨t,gt⟩ := big 0
    have markedNow : (history B t).any (dead B) = true :=
      List.any_eq_true.mpr ⟨v,cntMem.mp gt,d⟩
    have := go t
    simp [stopNow,markedNow] at this
  obtain ⟨t,e⟩ := escape_complete B (history B) long (grow_hist B) bounds
  exact ne ⟨t,by simp [stopNow,e]⟩

#print axioms stops


/-- Only the termination argument uses a witness. Execution tests stages from zero. -/
def search (p : Nat → Bool) (done : ∃ m, p m = true) (t : Nat)
    (no : ∀ i, i < t → p i = false) : {j : Nat // p j = true} :=
  if h : p t = true then ⟨t,h⟩
  else search p done (t+1) (fun i lt => by
    by_cases e : i = t
    · rw [e]; exact Bool.eq_false_iff.mpr h
    · exact no i (by omega))
termination_by (Classical.choose done) - t
decreasing_by
  have ht : t < Classical.choose done := by
    have e := Classical.choose_spec done
    apply Nat.lt_of_not_ge
    intro le
    rcases Nat.eq_or_lt_of_le le with eq|lt
    · exact h (eq ▸ e)
    · rw [no _ lt] at e; contradiction
  omega

def timeToDecision (B : Board w) :=
  search (fun t => stopNow B (history B t)) (stops B) 0 (by omega)

def solve (B : Board w) : Bool :=
  (bags B (history B (timeToDecision B).val)).isEmpty

theorem solve_iff (B : Board w) : solve B = true ↔ Absorbs B :=
  correct_stop (legal_hist B _) (timeToDecision B).property

def decidableAbsorption (B : Board w) : Decidable (Absorbs B) :=
  if h : solve B = true then .isTrue ((solve_iff B).mp h)
  else .isFalse (fun e => h ((solve_iff B).mpr e))

/-- A successful ordering bounds the length of every legal ordering. -/
theorem all_orders (a : Absorbs B) :
    ∃ m, ∀ W, Legal (net B) (init B) W →
      W.length ≤ m ∧ (Quiet (net B) (init B) (count W) → bags B W = []) := by
  obtain ⟨Z,l,h⟩ := a
  refine ⟨Z.length,fun W r => ⟨?_,fun q => same_end r q ⟨Z,l,h⟩⟩⟩
  exact BatchCuts.length_mono (least_action (fun _ => Nat.le_refl _) r (empty_quiet l h))

#print axioms solve_iff
#print axioms all_orders
end Strip
