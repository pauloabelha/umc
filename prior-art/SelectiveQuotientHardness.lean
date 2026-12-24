import OperationalQuotient
import SelectiveHardnessNetwork

/-! The vertex-cover construction has the actual ordinary quotient
language, not merely a native abstract path relation. The fixed
initial store is neutral and every terminal has a port representative. -/
namespace PriorArt.SelectiveQuotientHardness
open Network IOLanguage BoundaryInsulation OperationalQuotient
open SelectiveHardness SelectiveHardnessNetwork

variable {V E : Type} [DecidableEq V]
variable (a b : E → V) (distinct : ∀ e, a e ≠ b e)

theorem terminal_reps (o : Bool) :
    ∃ i p, (circuit a b).wire i p = .exit o := ⟨(),.inr o,rfl⟩

include distinct in
theorem quotient_iff_cover [DecidableEq (Input V E)]
    (mask : Input V E → Bool) (r : Input V E → Store E) :
    (∀ h, wrappedQuotient (circuit a b) entry mask r (constStore .neutral) h ↔
      ∃ calls, Decorated h calls ∧
        accepts (DirectedWiring.hidden (circuit a b) entry) (constStore .neutral) calls) ↔
    ∀ e, mask (.vertex (a e))=true ∨ mask (.vertex (b e))=true := by
  refine Iff.trans ?_ (literal_wrapper_iff a b distinct mask r)
  constructor
  · intro same h
    exact (wrapped_quotient_iff _ _ entry_inj (terminal_reps a b) mask r _ h).symm.trans
      ((same h).trans (strict_legal_iff _ _ _ h).symm)
  · intro same h
    exact (wrapped_quotient_iff _ _ entry_inj (terminal_reps a b) mask r _ h).trans
      ((same h).trans (strict_legal_iff _ _ _ h))

#print axioms quotient_iff_cover
end PriorArt.SelectiveQuotientHardness
