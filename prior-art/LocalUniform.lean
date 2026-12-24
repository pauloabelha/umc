import LocalObservation
import OperationalQuotient

/-! Uniform safety with one terminal and total calls. The result is
independent of the number of stores, site alphabet and visit bound. -/
namespace PriorArt.ShortCalls
open Network Common SelectiveOperational SelectiveResidual OperationalQuotient
variable {S P : Type}

def Calls.CrossTarget (C : Calls S P) (q : P) :=
  ∃ s p t, p ≠ q ∧ C.stop s p q t

theorem Calls.uniform_iff_cross (C : Calls S P) (W : P → Bool) :
    (∀ s, C.Safe W s) ↔ ∀ q, C.CrossTarget q → W q = true := by
  constructor
  · rintro safe q ⟨s,p,t,diff,stop⟩
    exact (C.safe_iff W s).mp (safe s) s p q t .start stop diff
  · intro cover s₀
    exact (C.safe_iff W s₀).mpr fun s p q t _ stop diff =>
      cover q ⟨s,p,t,diff,stop⟩

namespace Uniform
variable {J I O : Type} [DecidableEq J]
variable (c : Circuit J I O Unit S) (entry : P → J × I)

def Total := ∀ s p, ∃ t, moved c entry s (.inl p,.inr ()) t

def CrossTarget (q : P) := ∃ s p t, p ≠ q ∧ moved c entry s (.inl p,.inl q) t

theorem starts {s a t} (step : moved c entry s a t) : ∃ p, a.1 = .inl p := by
  obtain ⟨n,pos,step⟩ := step
  cases n with
  | zero => omega
  | succ n =>
    cases e : a.1 with
    | inl p => exact ⟨p,rfl⟩
    | inr z => simp [e,publicPos,run,advance] at step

theorem transfer (total : Total c entry) (s t h) :
    Legal (strict c entry) s h → Legal (strict c entry) t h := by
  induction h generalizing s t with
  | nil => exact id
  | cons a h ih =>
    rintro ⟨x,st,tail⟩
    rcases st with ⟨eq,_⟩|⟨z,eq,step⟩
    · exact ⟨t,Or.inl ⟨eq,rfl⟩,ih _ _ tail⟩
    · obtain ⟨p,e⟩ := starts c entry step
      have ha : a = (.inl p,.inr ()) := Prod.ext e eq
      subst a
      obtain ⟨y,call⟩ := total t p
      exact ⟨y,Or.inr ⟨(),rfl,call⟩,ih _ _ tail⟩

theorem dangerous_iff_cross (total : Total c entry) (q : P) :
    Dangerous (strict c entry) (extra c entry) q ↔ CrossTarget c entry q := by
  constructor
  · rintro ⟨s,a,t,⟨e,step⟩,h,tail,bad⟩
    obtain ⟨p,hp⟩ := starts c entry step
    have ha : a = (.inl p,.inl q) := Prod.ext hp e
    subst a
    refine ⟨s,p,t,?_,step⟩
    intro eq
    subst p
    exact bad ⟨s,Or.inl ⟨rfl,rfl⟩,transfer c entry total _ _ _ tail⟩
  · rintro ⟨s,p,t,diff,step⟩
    refine ⟨s,(.inl p,.inl q),t,⟨rfl,step⟩,[],trivial,?_⟩
    rintro ⟨_,⟨e,_⟩|⟨_,e,_⟩,_⟩
    · exact diff (Sum.inl.inj e)
    · cases e

theorem quotient_iff_cross [DecidableEq P] (total : Total c entry)
    (inject : Function.Injective entry)
    (outlet : ∀ z : Unit, ∃ j o, c.wire j o = .exit z)
    (W : P → Bool) (r : P → S) :
    (∀ s h, wrappedQuotient c entry W r s h ↔ Legal (strict c entry) s h) ↔
      ∀ q, CrossTarget c entry q → W q = true := by
  rw [quotient_uniform_iff c entry inject outlet W r]
  simp only [dangerous_iff_cross c entry total]

end Uniform
#print axioms Calls.uniform_iff_cross
#print axioms Uniform.quotient_iff_cross
end PriorArt.ShortCalls
