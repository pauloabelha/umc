import Abelian

/-!
# Checking a finite claim of arrival

An extension of Lemma 1 of Dohrau et al., *ARRIVAL: A zero-player graph
game in NP ∩ coNP*, https://arxiv.org/abs/1605.03546. Here the network
may have infinitely many vertices, arbitrary destination stacks and
several exits. Only the certificate is finite.

A batch makes a tally of destinations from a finite collection of
independent local prefixes. It can enumerate the vertices in any order.
It need not follow the marble or even start at its launch point.
-/

namespace SingleInlet
namespace SwitchingFlow
variable {V E : Type} [DecidableEq V] [DecidableEq E]
variable {N : Network V E} {a b : V → Nat} {f : Position V E → Nat}
variable {n : Nat} {p : Position V E} {e : E}

inductive Batch (N : Network V E) [DecidableEq V] [DecidableEq E] :
    (V → Nat) → (V → Nat) → (Position V E → Nat) → Nat → Prop
  | empty (s : V → Nat) : Batch N s s (fun _ => 0) 0
  | record {s t f n} (v : V) :
      Batch N (add s v) t f n →
      Batch N s t (add f (N v (s v))) (n+1)

/-- Each vertex receives as many visits as it spends. The one exception
    among all positions is a single unspent visit at the desired exit. -/
def Balance (a b : V → Nat) (p : Position V E) (e : E)
    (f : Position V E → Nat) : Prop :=
  (∀ v, a v + add f p (.inl v) = b v) ∧
  (∀ x, add f p (.inr x) = if x = e then 1 else 0)

private theorem swap {X : Type} [DecidableEq X] (g : X → Nat) (u v : X) :
    add (add g u) v = add (add g v) u := by
  funext x
  simp only [add]
  omega

/-- Pull the first available departure at v out of an unordered tally.
    A departure at a different vertex leaves that ticket unchanged. -/
private theorem pull (plan : Batch N a b f n) (v : V) (used : a v < b v) :
    ∃ g m, n = m+1 ∧ f = add g (N v (a v)) ∧ Batch N (add a v) b g m := by
  induction plan with
  | empty => exact (Nat.lt_irrefl _ used).elim
  | @record s t f n u rest ih =>
    by_cases same : v = u
    · subst u
      exact ⟨_,_,rfl,rfl,rest⟩
    obtain ⟨g,m,rfl,hf,other⟩ := ih (by simpa [add,same] using used)
    rw [swap s u v] at other
    have lifted := Batch.record (s := add s v) u other
    simp only [add,if_neg (Ne.symm same),Nat.add_zero] at lifted
    refine ⟨add g (N u (s u)), _,rfl,?_,lifted⟩
    rw [hf,swap]
    simp [add,same]

/-- Erasing a ticket moves the source to that ticket's destination. -/
private theorem cancel {v : V} {q : Position V E}
    (ok : Balance a b (.inl v) e (add f q)) : Balance (add a v) b q e f := by
  constructor
  · intro u
    have h := ok.1 u
    simp only [add, Sum.inl.injEq] at h ⊢
    omega
  · intro x
    simpa [add] using ok.2 x

/-- A balanced finite plan forces a genuine terminating run. Unused
    cycles in the plan need not be traversed. -/
theorem sound (plan : Batch N a b f n) (ok : Balance a b p e f) :
    ∃ d, Run N a p d e := by
  induction n generalizing a p f with
  | zero =>
    cases p with
    | inl v =>
      cases plan
      simpa [add] using ok.1 v
    | inr x =>
      by_cases h : x = e
      · subst x; exact ⟨_,.exit _ _⟩
      · simpa [add,h] using ok.2 x
  | succ k ih =>
    cases p with
    | inl v =>
      have need : a v < b v := by
        have h := ok.1 v
        simp [add] at h
        omega
      obtain ⟨g,m,hm,rfl,tail⟩ := pull plan v need
      have eq := Nat.succ.inj hm
      subst m
      obtain ⟨d,run⟩ := ih tail (cancel ok)
      exact ⟨d, .visit run⟩
    | inr x =>
      by_cases h : x = e
      · subst x; exact ⟨_,.exit _ _⟩
      · have bad := ok.2 x
        simp [add,h] at bad

theorem complete (r : Run N a p b e) : ∃ f n, Batch N a b f n ∧ Balance a b p e f := by
  induction r with
  | exit s x => exact ⟨_,_,.empty s, by simp [Balance,add]⟩
  | @visit s t v x _ ih =>
    obtain ⟨g,n,tail,h⟩ := ih
    refine ⟨_,_, .record v tail, ?_, ?_⟩
    · intro u
      have eq := h.1 u
      simp only [add, Sum.inl.injEq] at eq ⊢
      omega
    · intro y
      simpa [add] using h.2 y

theorem arrival : (∃ d, Run N a p d e) ↔ ∃ b f n, Batch N a b f n ∧ Balance a b p e f := by
  constructor
  · rintro ⟨d,r⟩
    exact ⟨d, complete r⟩
  · rintro ⟨_,_,_,plan,ok⟩
    exact sound plan ok

#print axioms arrival
end SwitchingFlow
end SingleInlet
