import Prefix

namespace FixedNeighbor.SignedReplay

inductive SourceRun : Nat → Config → Config → Prop
  | nil (c) : SourceRun 0 c c
  | more {n c f d q} : instruction (output c) = some (d,q) →
      SourceRun n (successor c d q) f → SourceRun (n+1) c f

theorem Prefix.weaken {lo hi newLo newHi : Int} {n : Nat} {c f : Config}
    (p : Prefix lo hi n c f) (l : newLo ≤ lo) (r : hi ≤ newHi) :
    Prefix newLo newHi n c f := by
  induction p with
  | nil h => exact .nil ⟨Int.le_trans l h.1,Int.le_trans h.2 r⟩
  | more h kind _ ih => exact .more ⟨Int.le_trans l h.1,Int.le_trans h.2 r⟩ kind ih

theorem some_capacity {n : Nat} {c f : Config} (run : SourceRun n c f) :
    ∃ lo hi, Prefix lo hi n c f := by
  induction run with
  | nil c => exact ⟨c.head,c.head,.nil ⟨Int.le_refl _,Int.le_refl _⟩⟩
  | @more n c f d q kind _ ih =>
    obtain ⟨lo,hi,tail⟩ := ih
    refine ⟨min lo c.head,max hi c.head,.more ?_ kind (tail.weaken ?_ ?_)⟩
    · exact ⟨Int.min_le_right _ _,Int.le_max_right _ _⟩
    · exact Int.min_le_left _ _
    · exact Int.le_max_left _ _

/-- The encoder interface states its actual finite inscription through
    Option: no inscription is interpreted as Minsky symbol zero. -/
def load (image : Int → Option Sym) (x : Int) : Sym := (image x).getD 0

def FiniteImage (image : Int → Option Sym) (lo hi : Int) : Prop :=
  ∀ x, x < lo ∨ hi < x → image x = none

theorem init_blank_outside (image : Int → Option Sym) (support : FiniteImage image oldLo oldHi)
    (a : Address lo hi) (outside : a.val < oldLo ∨ oldHi < a.val) :
    initStore (load image) a = initial[0]! := by
  simp [initStore,load,support a.val outside]

theorem init_agrees_on_overlap (image : Int → Option Sym)
    (a : Address oldLo oldHi) (b : Address lo hi) (same : a.val = b.val) :
    initStore (load image) a = initStore (load image) b := by simp [initStore,same]

theorem prefix_in_any_wider_array {n : Nat} {c f : Config}
    (small : Prefix oldLo oldHi n c f) (l : lo ≤ oldLo) (r : oldHi ≤ hi)
    (image : Int → Option Sym) (encoded : c.tape = load image) :
    ∃ p : Prefix lo hi n c f, ∃ clocks, n ≤ clocks ∧ clocks ≤ 1500*n ∧ ∃ t,
      Steps (signedWire lo hi) clocks (actualInlet c p.start) (initStore (load image))
        (actualInlet f p.finish) t ∧ bankMatches f.tape t := by
  let p := small.weaken l r
  have ready : bankMatches c.tape (initStore (lo:=lo) (hi:=hi) (load image)) := by
    rw [encoded]
    exact initialized _
  exact ⟨p,replay_prefix p _ ready⟩

/-- Any *finite* source prefix from an explicitly represented finite
    inscription has a sufficient capacity. The interval also contains the
    whole declared inscription, not just the positions already visited. -/
theorem finite_prefix_with_inscription {n : Nat} {c f : Config} (run : SourceRun n c f)
    (image : Int → Option Sym) (encoded : c.tape = load image)
    (support : FiniteImage image inLo inHi) :
    ∃ lo hi, lo ≤ inLo ∧ inHi ≤ hi ∧
      (∀ a : Address lo hi, a.val < inLo ∨ inHi < a.val →
        initStore (load image) a = initial[0]!) ∧
      ∃ p : Prefix lo hi n c f, ∃ clocks, n ≤ clocks ∧ clocks ≤ 1500*n ∧ ∃ t,
        Steps (signedWire lo hi) clocks (actualInlet c p.start) (initStore (load image))
          (actualInlet f p.finish) t ∧ bankMatches f.tape t := by
  obtain ⟨pLo,pHi,p⟩ := some_capacity run
  refine ⟨min pLo inLo,max pHi inHi,Int.min_le_right _ _,Int.le_max_right _ _,?_ ,
           prefix_in_any_wider_array p (Int.min_le_left _ _) (Int.le_max_left _ _) image encoded⟩
  exact fun a h => init_blank_outside image support a h

#print axioms some_capacity
#print axioms finite_prefix_with_inscription
end FixedNeighbor.SignedReplay
