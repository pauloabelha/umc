import Std

/-! A bounded, lazy wiring certificate for the ideal one- and two-rocker
model. The search binds an outlet once, on its first contact. A successful
full wiring must be a branch of that search. -/
namespace Libbey.LowerBound

abbrev Wire := Nat → Nat
abbrev PartialWire := List (Nat × Nat)

/-- A call fixes both endpoint and retained state, not just an exit. -/
structure Call where
  inlet : Nat
  before : Nat
  outlet : Nat
  after : Nat
  deriving Repr, DecidableEq

def lookup (p : PartialWire) (o : Nat) : Option Nat :=
  (p.find? fun x => x.1 == o).map Prod.snd

def compatible (w : Wire) (p : PartialWire) : Prop :=
  ∀ o d, lookup p o = some d → w o = d

theorem lookup_cons (p : PartialWire) (o d k : Nat) :
    lookup ((o,d)::p) k = if o = k then some d else lookup p k := by
  by_cases h : o = k <;> simp [lookup,h]

theorem extend_compatible {w : Wire} {p : PartialWire}
    (h : compatible w p) (o : Nat) : compatible w ((o,w o)::p) := by
  intro k d e
  rw [lookup_cons] at e
  split at e
  · rename_i eq
    subst k
    simpa using e
  · exact h k d e

/-- Numeric representation of contact C,D,F,E: the inlet selects the
new bit, the old bit selects one of its two outputs. -/
def contact (p s : Nat) : Nat × Nat :=
  let r := p / 2
  let target := p % 2
  let old := (s / 2^r) % 2
  (4*r + 2*target + old, s - old*2^r + target*2^r)

/-- Execute four specified calls under a total fixed wiring. A unit of fuel
is either one contact or the bookkeeping transition to the next call. -/
def full (ports : Nat) (w : Wire) : Nat → List Call → Nat → Nat → List (Nat × Nat) → Bool
  | 0, cs, _, _, _ => cs.isEmpty
  | _+1, [], _, _, _ => true
  | f+1, c::cs, p, s, seen =>
    if p < ports then
      if seen.contains (p,s) then false else
      let (o,s') := contact p s
      full ports w f (c::cs) (w o) s' ((p,s)::seen)
    else if p == c.outlet && s == c.after then
      match cs with
      | [] => true
      | d::_ => full ports w f cs d.inlet d.before []
    else false

/-- Exhaust only presently unknown wires, not all total functions. -/
def search (ports : Nat) : Nat → PartialWire → List Call → Nat → Nat → List (Nat × Nat) → Bool
  | 0, _, cs, _, _, _ => cs.isEmpty
  | _+1, _, [], _, _, _ => true
  | f+1, pw, c::cs, p, s, seen =>
    if p < ports then
      if seen.contains (p,s) then false else
      let (o,s') := contact p s
      match lookup pw o with
      | some d => search ports f pw (c::cs) d s' ((p,s)::seen)
      | none =>
        (List.range (ports+3)).any fun d =>
          search ports f ((o,d)::pw) (c::cs) d s' ((p,s)::seen)
    else if p == c.outlet && s == c.after then
      match cs with
      | [] => true
      | d::_ => search ports f pw cs d.inlet d.before []
    else false

theorem full_implies_search {ports : Nat} (w : Wire)
    (bounded : ∀ o, w o < ports+3) (fuel : Nat)
    (pw : PartialWire) (h : compatible w pw) (cs : List Call) (p s : Nat) (seen : List (Nat × Nat))
    (ok : full ports w fuel cs p s seen = true) :
    search ports fuel pw cs p s seen = true := by
  induction fuel generalizing pw cs p s seen with
  | zero => simpa [full,search] using ok
  | succ f ih =>
    cases cs with
    | nil => rfl
    | cons c cs =>
      simp only [full,search] at ok ⊢
      by_cases hp : p < ports
      · simp only [if_pos hp] at ok ⊢
        by_cases hl : seen.contains (p,s) = true
        · rw [if_pos hl] at ok; contradiction
        · rw [if_neg hl] at ok ⊢
          cases e : lookup pw (contact p s).1 with
          | some d =>
            have eq := h _ _ e
            rw [← eq]
            exact ih pw h _ _ _ _ ok
          | none =>
            change (List.range (ports+3)).any _ = true
            apply List.any_eq_true.mpr
            refine ⟨w (contact p s).1, List.mem_range.mpr (bounded _), ?_⟩
            exact ih _ (extend_compatible h _) _ _ _ _ ok
      · simp only [if_neg hp] at ok ⊢
        by_cases he : (p == c.outlet && s == c.after) = true
        · simp only [he, if_true] at ok ⊢
          cases cs with
          | nil => rfl
          | cons d ds => exact ih pw h _ _ _ _ ok
        · simp [he] at ok

def calls (ports sense toggle other : Nat) : List Call :=
  [⟨sense,0,ports,other⟩, ⟨sense,other,ports+1,0⟩,
   ⟨toggle,0,ports+2,other⟩, ⟨toggle,other,ports+2,0⟩]

def caseCheck (ports sense toggle other : Nat) : Bool :=
  search ports (4*(ports*(2^(ports/2))+1)) [] (calls ports sense toggle other) sense 0 []

theorem reject_if_false {ports sense toggle other : Nat}
    (h : caseCheck ports sense toggle other = false)
    (w : Wire) (bounded : ∀ o, w o < ports+3) :
    full ports w (4*(ports*(2^(ports/2))+1))
        (calls ports sense toggle other) sense 0 [] = false := by
  cases e : full ports w (4*(ports*(2^(ports/2))+1))
        (calls ports sense toggle other) sense 0 [] with
  | false => rfl
  | true =>
    have s := full_implies_search w bounded _ [] (by intro o d he; simp [lookup] at he) _ _ _ _ e
    change caseCheck ports sense toggle other = true at s
    rw [h] at s
    contradiction

end Libbey.LowerBound

namespace Libbey.LowerBound

set_option maxRecDepth 100000 in
set_option maxHeartbeats 0 in
theorem a_b : caseCheck 2 0 1 1 = false := by decide

#print axioms a_b
#print axioms reject_if_false
end Libbey.LowerBound

namespace Libbey.LowerBound
set_option maxRecDepth 100000 in
set_option maxHeartbeats 0 in
theorem b_a : caseCheck 2 1 0 1 = false := by decide

theorem one_rocker_normalized (s t : Nat) (hs : s < 2) (ht : t < 2)
    (hne : s ≠ t) (w : Wire) (hw : ∀ o, w o < 5) :
    full 2 w 20 (calls 2 s t 1) s 0 [] = false := by
  have hc : (s = 0 ∧ t = 1) ∨ (s = 1 ∧ t = 0) := by omega
  rcases hc with ⟨rfl,rfl⟩ | ⟨rfl,rfl⟩
  · exact reject_if_false a_b w hw
  · exact reject_if_false b_a w hw

#print axioms one_rocker_normalized
end Libbey.LowerBound
