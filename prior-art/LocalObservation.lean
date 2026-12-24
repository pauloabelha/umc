import SelectiveOperational

/-! Total one-terminal calls. A positive pre-exit observation may be a
self-return with a store effect, even though its strict reading is inert.
This file eliminates the strict-language monitor in just this case. -/

namespace PriorArt.ShortCalls
open SelectiveResidual
variable {S P : Type}

abbrev Letter (P : Type) := ((P ⊕ Unit) × (P ⊕ Unit))

structure Calls (S P : Type) where
  finish : S → P → S
  stop : S → P → P → S → Prop

namespace Calls
variable (C : Calls S P) (W : P → Bool)

def strict (s : S) (a : Letter P) (t : S) : Prop :=
  (a.1 = a.2 ∧ s = t) ∨ ∃ p, a = (.inl p, .inr ()) ∧ t = C.finish s p

def extra (q : P) (s : S) (a : Letter P) (t : S) : Prop :=
  ∃ p, a = (.inl p,.inl q) ∧ C.stop s p q t

abbrev ordinary := WithExtra C.strict C.extra W

def Safe (s : S) := ∀ h, Legal (C.ordinary W) s h ↔ Legal C.strict s h

inductive Reach (s₀ : S) : S → Prop
  | start : Reach s₀ s₀
  | call {s} (h : Reach s₀ s) (p : P) : Reach s₀ (C.finish s p)
  | pause {s p t} (h : Reach s₀ s) (un : W p = false)
      (step : C.stop s p p t) : Reach s₀ t

theorem total (s t : S) (a : Letter P) (step : C.strict s a t) (x : S) :
    ∃ y, C.strict x a y := by
  rcases step with ⟨e, _⟩ | ⟨p, e, _⟩
  · exact ⟨x, Or.inl ⟨e,rfl⟩⟩
  · exact ⟨_, Or.inr ⟨p,e,rfl⟩⟩

theorem transfer (s t : S) (h : List (Letter P)) :
    Legal C.strict s h → Legal C.strict t h := by
  induction h generalizing s t with
  | nil => exact id
  | cons a h ih =>
    rintro ⟨x,step,tail⟩
    obtain ⟨y,e⟩ := C.total _ _ _ step t
    exact ⟨y,e,ih x y tail⟩

theorem safe_after {s t a} (ok : C.Safe W s) (e : C.ordinary W s a t) :
    C.Safe W t := by
  intro h
  refine ⟨fun h' => ?_, legal_mono (fun _ _ _ st => Or.inl st) t h⟩
  obtain ⟨x,_,tail⟩ := (ok (a::h)).mp ⟨t,e,h'⟩
  exact C.transfer _ _ _ tail

theorem safe_reach {s₀ s} (ok : C.Safe W s₀) (r : C.Reach W s₀ s) : C.Safe W s := by
  induction r with
  | start => exact ok
  | call _ p ih =>
    exact C.safe_after W ih (a := (.inl p,.inr ())) (Or.inl (Or.inr ⟨p,rfl,rfl⟩))
  | @pause s p t _ un st ih =>
    exact C.safe_after W ih (a := (.inl p,.inl p)) (Or.inr ⟨p,un,p,rfl,st⟩)

theorem safe_iff (s₀ : S) :
    C.Safe W s₀ ↔ ∀ s p q t, C.Reach W s₀ s → C.stop s p q t → p ≠ q → W q = true := by
  constructor
  · intro ok s p q t r st diff
    cases h : W q with
    | true => rfl
    | false =>
      have bad : Legal (C.ordinary W) s [(.inl p,.inl q)] :=
        ⟨t,Or.inr ⟨q,h,p,rfl,st⟩,trivial⟩
      obtain ⟨_, ⟨eq,_⟩ | ⟨_,falseEq,_⟩, _⟩ := (C.safe_reach W ok r _).mp bad
      · exact (diff (Sum.inl.inj eq)).elim
      · cases falseEq
  · intro covered h
    refine ⟨?_, legal_mono (fun _ _ _ st => Or.inl st) s₀ h⟩
    suffices ∀ s, C.Reach W s₀ s → Legal (C.ordinary W) s h → Legal C.strict s h from
      this _ .start
    induction h with
    | nil => exact fun _ _ h => h
    | cons a h ih =>
      rintro s r ⟨t,(st | ⟨q,un,p,rfl,step⟩),tail⟩
      · refine ⟨t,st,ih t ?_ tail⟩
        rcases st with ⟨_,rfl⟩ | ⟨p,_,rfl⟩
        · exact r
        · exact .call r p
      · have eq : p = q := by
          apply Classical.byContradiction
          intro diff
          have := covered s p q t r step diff
          simp [un] at this
        subst q
        exact ⟨s,Or.inl ⟨rfl,rfl⟩,C.transfer t s h (ih t (.pause r un step) tail)⟩

end Calls
end PriorArt.ShortCalls
