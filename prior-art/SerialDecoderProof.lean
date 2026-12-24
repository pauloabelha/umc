import SerialGeneralRouting
import SerialRAMMacro

namespace MarbleCore.SerialRAMGenerator
open PriorArt Certificate HierarchicalReceipt Common
open RegisterCell

def foldRemaining (a : Nat) : Nat → Nat → Nat
  | 0,p => p
  | n+1,p => foldRemaining a n (2*p+(bitAt a n).toNat)

theorem bit_number (a n : Nat) : (bitAt a n).toNat = (a/2^n)%2 := by
  have bound : (a/2^n)%2 < 2 := Nat.mod_lt _ (by decide)
  have cases : (a/2^n)%2 = 0 ∨ (a/2^n)%2 = 1 := by omega
  rcases cases with z | o
  · simp [bitAt,z]
  · simp [bitAt,o]

theorem mod_split (a n : Nat) :
    a % 2^(n+1) = a % 2^n + 2^n * (bitAt a n).toNat := by
  rw [Nat.pow_succ,bit_number]
  have h := Nat.mod_add_div (a % (2^n*2)) (2^n)
  rw [Nat.mod_mul_right_mod,Nat.mod_mul_right_div_self] at h
  exact h.symm

theorem fold_correct (a n p : Nat) :
    foldRemaining a n p = 2^n*p + a%2^n := by
  induction n generalizing p with
  | zero => simp [foldRemaining,Nat.mod_one]
  | succ n ih =>
    rw [foldRemaining,ih,mod_split,Nat.pow_succ]
    simp only [Nat.mul_add,Nat.mul_assoc]
    omega

/-- The actual retained-state reader cell is visited once at every
binary decision. Its physical trace is composed with the next cell's
trace, until the actual last output reaches the selected memory port. -/
theorem decoder_walk (s : Shape) (a ctx d p n : Nat) (memWords : List Nat) (extWord : Nat)
    (hc : ctx < contexts s) (length : d+n = s.k) (positive : n > 0) (hp : p < 2^d) :
    ∃ es, replay (layout s) es
        (cfg (call (node s ctx (heap d p)) .read) (logical s a memWords extWord)) =
      some (cfg (contextDestination s ctx (foldRemaining a n p)) (logical s a memWords extWord)) ∧
      es.length = 12*n ∧ TreeRAM12.contacts es = 84*n := by
  induction n generalizing d p with
  | zero => omega
  | succ n ih =>
    have hd : d < s.k := by omega
    obtain ⟨es,first,len,cost⟩ := read_decoder_cell s a ctx d p memWords extWord hc hd hp
    have idx : s.k-1-d = n := by omega
    rw [idx] at first
    let b := (bitAt a n).toNat
    have hb : b < 2 := by unfold b; cases bitAt a n <;> decide
    change replay _ es _ = some (cfg (continuation s (node s ctx (heap d p)) b) _) at first
    have childBound := prefix_child_bound hp hb
    cases n with
    | zero =>
      have last := decoder_finish s ctx d p b hc (by omega) hp hb
      rw [last] at first
      exact ⟨es,first,by simpa using len,by simpa using cost⟩
    | succ n =>
      have hop := decoder_step s ctx d p b hc (by omega) hp hb
      rw [hop] at first
      obtain ⟨tail,hr,tl,tc⟩ := ih (d+1) (2*p+b) (by omega) (by omega) childBound
      refine ⟨es++tail,?_,?_,?_⟩
      · rw [replay_append,first]; exact hr
      · simp only [List.length_append,len,tl,Nat.mul_succ]
        omega
      · rw [SerialRAM12.contacts_append,cost,tc,Nat.mul_succ]
        omega

/-- A parameterized, actual binary address-routing theorem. Exactly k
local register reads, 12k primitive switch calls and 84k modeled contact
budget, no retained state alteration. General whole-word transfer and
address-copy write coordination are separate proof obligations. -/
theorem decoder_exact (s : Shape) (a ctx : Nat) (memWords : List Nat) (extWord : Nat)
    (wordsBound : a < words s) (hc : ctx < contexts s) :
    ∃ es, replay (layout s) es
        (cfg (decoderEntry s ctx) (logical s a memWords extWord)) =
      some (cfg (contextDestination s ctx a) (logical s a memWords extWord)) ∧
      es.length = 12*s.k ∧ TreeRAM12.contacts es = 84*s.k := by
  by_cases zero : s.k = 0
  · have ae : a = 0 := by simp [words,zero] at wordsBound; omega
    subst a
    exact ⟨[],by simp [decoderEntry,nodes,words,zero,replay],
      by simp [zero],by simp [zero,TreeRAM12.contacts]⟩
  · have pos : 0 < s.k := by omega
    obtain ⟨es,rr,len,cost⟩ :=
      decoder_walk s a ctx 0 0 s.k memWords extWord hc (by simp) pos (by decide)
    have npos : nodes s ≠ 0 := by
      have q : 2^0 < 2^s.k := Nat.pow_lt_pow_right (by decide) pos
      simp [nodes,words]; omega
    have fc : foldRemaining a s.k 0 = a := by
      change a < 2^s.k at wordsBound
      rw [fold_correct,Nat.mul_zero,Nat.zero_add,Nat.mod_eq_of_lt wordsBound]
    simp only [decoderEntry,if_neg npos]
    rw [fc] at rr
    exact ⟨es,rr,len,cost⟩

#print axioms fold_correct
#print axioms decoder_walk
#print axioms decoder_exact
end MarbleCore.SerialRAMGenerator
