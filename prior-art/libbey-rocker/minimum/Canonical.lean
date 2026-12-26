import Relabel
namespace Libbey.LowerBound

abbrev Encoding := Nat × Nat × Nat
def sw (x : Encoding) : Encoding := (swapPort x.1,swapPort x.2.1,swapState x.2.2)
def inv (x : Encoding) : Encoding := (flipPort x.1 x.2.2,flipPort x.2.1 x.2.2,x.2.2)
def order (x : Encoding) : Nat := 4*x.1+x.2.1

/-- First number the sense rocker as the first physical site, then pick
the lower inlet notation of the two abstract bit encodings. -/
def canonical (x : Encoding) : Encoding :=
  let y := if x.1 < 2 then x else sw x
  if order (inv y) < order y then inv y else y

def representatives : List Encoding :=
  [(0,1,1),(0,1,2),(0,1,3),(0,2,1),(0,2,2),
   (0,2,3),(0,3,1),(0,3,3),(1,0,2),(1,2,2)]

theorem canonical_mem {s t a : Nat} (hs : s < 4) (ht : t < 4) (hne : s ≠ t)
    (pos : 0 < a) (ha : a < 4) :
    canonical (s,t,a) ∈ representatives := by
  have ss : s=0 ∨ s=1 ∨ s=2 ∨ s=3 := by omega
  have tt : t=0 ∨ t=1 ∨ t=2 ∨ t=3 := by omega
  have aa : a=1 ∨ a=2 ∨ a=3 := by omega
  rcases ss with rfl|rfl|rfl|rfl <;> rcases tt with rfl|rfl|rfl|rfl <;>
    rcases aa with rfl|rfl|rfl <;> (first | contradiction | decide)

def accepts (w : Wire) (x : Encoding) : Prop :=
  Realizes 4 w (calls 4 x.1 x.2.1 x.2.2)
def valid (x : Encoding) : Prop := x.1 < 4 ∧ x.2.1 < 4 ∧ x.2.2 < 4
def legal (w : Wire) : Prop := ∀ o, w o < 7

theorem canonical_realizes {w x} (r : accepts w x) (h : valid x) (hw : legal w) :
    ∃ w', legal w' ∧ accepts w' (canonical x) := by
  unfold canonical
  by_cases first : x.1 < 2
  · simp only [if_pos first]
    by_cases smaller : order (inv x) < order x
    · simp only [if_pos smaller]
      exact ⟨invertWire (flipWire 4 w x.2.2),
        invertWire_bound (flipWire_bound (Or.inr rfl) hw h.2.2),
        invert_calls r h.1 h.2.1 h.2.2⟩
    · exact ⟨w,hw,by simpa [smaller] using r⟩
  · simp only [if_neg first]
    have rs : accepts (swapWire w) (sw x) := swap_calls r h.1 h.2.1 h.2.2
    have hv : valid (sw x) := ⟨swapPort_bound h.1,swapPort_bound h.2.1,swapState_bound h.2.2⟩
    have ws := swapWire_bound hw
    by_cases smaller : order (inv (sw x)) < order (sw x)
    · simp only [if_pos smaller]
      exact ⟨invertWire (flipWire 4 (swapWire w) (sw x).2.2),
        invertWire_bound (flipWire_bound (Or.inr rfl) ws hv.2.2),
        invert_calls rs hv.1 hv.2.1 hv.2.2⟩
    · exact ⟨swapWire w,ws,by simpa [smaller] using rs⟩

/-- Finite rejection certificates are the only remaining obligations.
No arbitrary trace-length assumption appears in the theorem. -/
theorem no_case {s t a : Nat} (ha : a < 4)
    (cert : caseCheck 4 s t a = false) (w : Wire) (hw : legal w) :
    ¬ accepts w (s,t,a) := by
  intro r
  have h := r.checked (Or.inr rfl) (by intro c hc; simp [calls] at hc; rcases hc with rfl|rfl|rfl|rfl <;> simp [ha]) 68 (by simp [calls])
  change full 4 w 68 (calls 4 s t a) s 0 [] = true at h
  rw [reject_if_false cert w hw] at h
  contradiction

theorem no_two_of_certificates
    (certs : ∀ x ∈ representatives, caseCheck 4 x.1 x.2.1 x.2.2 = false)
    {s t a : Nat} {w : Wire}
    (hw : legal w) (hs : s < 4) (ht : t < 4) (hne : s ≠ t)
    (pos : 0 < a) (ha : a < 4) :
    ¬ Realizes 4 w (calls 4 s t a) := by
  intro r
  obtain ⟨w',hw',r'⟩ := canonical_realizes (x:=(s,t,a)) r ⟨hs,ht,ha⟩ hw
  have mem := canonical_mem hs ht hne pos ha
  have cert := certs _ mem
  have hstate : (canonical (s,t,a)).2.2 < 4 := by
    have h : ∀ x ∈ representatives, x.2.2 < 4 := by decide
    exact h _ mem
  exact no_case hstate cert w' hw' r'

#print axioms canonical_realizes
#print axioms no_two_of_certificates
end Libbey.LowerBound
