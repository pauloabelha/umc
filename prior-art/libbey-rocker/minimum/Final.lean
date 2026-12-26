import Canonical
import Witness
import Case011
import Case012
import Case013
import Case021
import Case022
import Case023
import Case031
import Case033
import Case102
import Case122
namespace Libbey.LowerBound

theorem representatives_rejected :
    ∀ x ∈ representatives, caseCheck 4 x.1 x.2.1 x.2.2 = false := by
  intro x h
  simp only [representatives,List.mem_cons,List.not_mem_nil,or_false] at h
  rcases h with rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl
  · exact c011
  · exact c012
  · exact c013
  · exact c021
  · exact c022
  · exact c023
  · exact c031
  · exact c033
  · exact c102
  · exact c122

theorem no_two_rocker_normalized {s t a : Nat} {w : Wire}
    (hw : legal w) (hs : s < 4) (ht : t < 4) (hne : s ≠ t)
    (pos : 0 < a) (ha : a < 4) :
    ¬ Realizes 4 w (calls 4 s t a) :=
  no_two_of_certificates representatives_rejected hw hs ht hne pos ha

/-- No two-rocker network with two distinct public inlets and two
distinct ready states meets all four first-exit contracts. The
termination witnesses are arbitrary finite routes, not fuel-limited. -/
theorem no_two_rocker {sense toggle ready0 ready1 : Nat} {w : Wire}
    (hw : legal w) (hs : sense < 4) (ht : toggle < 4) (hst : sense ≠ toggle)
    (h0 : ready0 < 4) (h1 : ready1 < 4) (h01 : ready0 ≠ ready1) :
    ¬ Realizes 4 w (callsFrom 4 sense toggle ready0 ready1) := by
  intro rs
  obtain ⟨w',s,t,a,hw',hs',ht',hst',pos,ha,rs'⟩ :=
    normalize (Or.inr rfl) hw hs ht hst h0 h1 h01 rs
  exact no_two_rocker_normalized hw' hs' ht' hst' pos ha rs'

/-- Number of inlets is twice the number of rockers. This theorem
contains the structural model separately from the actual three-site
witness. No geometric or multi-token inference follows. -/
theorem minimum_three :
    (∃ w : Wire, (∀ o, w o < 9) ∧ Realizes 6 w (calls 6 0 2 1)) ∧
    (∀ w : Wire, (∀ o, w o < 5) → ∀ s t r0 r1 : Nat,
      s < 2 → t < 2 → s ≠ t → r0 < 2 → r1 < 2 → r0 ≠ r1 →
      ¬ Realizes 2 w (callsFrom 2 s t r0 r1)) ∧
    (∀ w : Wire, (∀ o, w o < 7) → ∀ s t r0 r1 : Nat,
      s < 4 → t < 4 → s ≠ t → r0 < 4 → r1 < 4 → r0 ≠ r1 →
      ¬ Realizes 4 w (callsFrom 4 s t r0 r1)) := by
  refine ⟨⟨witnessWire,witness_bounded,three_rocker_realizes⟩,?_,?_⟩
  · intro w hw s t r0 r1 hs ht hst h0 h1 h01
    exact no_one_rocker hw hs ht hst h0 h1 h01
  · intro w hw s t r0 r1 hs ht hst h0 h1 h01
    exact no_two_rocker hw hs ht hst h0 h1 h01

#print axioms representatives_rejected
#print axioms no_two_rocker
#print axioms minimum_three
end Libbey.LowerBound
