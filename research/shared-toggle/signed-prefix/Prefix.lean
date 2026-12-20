import Replay

namespace FixedNeighbor.SignedReplay

/-- Actual consecutive primitive steps, not observation ticks. -/
inductive Steps [DecidableEq Cell] (wire : Wire Cell Terminal) :
    Nat → Pos Cell Terminal → Store Cell → Pos Cell Terminal → Store Cell → Prop
  | nil (p s) : Steps wire 0 p s p s
  | more {n p s p₁ s₁ p₂ s₂} :
      step wire p s = some (p₁,s₁) → Steps wire n p₁ s₁ p₂ s₂ →
      Steps wire (n+1) p s p₂ s₂

theorem Within.steps [DecidableEq Cell] {wire : Wire Cell Terminal}
    {a k p s q t} (h : Within wire a k p s q t) : Steps wire k p s q t := by
  induction h with
  | nil => exact Steps.nil _ _
  | more _ move _ rest => exact Steps.more move rest

theorem Steps.append [DecidableEq Cell] {wire : Wire Cell Terminal}
    {k l p s q t r u} (x : Steps wire k p s q t) (y : Steps wire l q t r u) :
    Steps wire (k+l) p s r u := by
  induction x with
  | nil => simpa using y
  | more move _ rest =>
    simpa [Nat.succ_add] using Steps.more move (rest y)

/-- Only true moves are in a prefix. An overflow or a halt is an optional next
    transaction, treated by the separate terminal theorem below. -/
inductive Prefix (lo hi : Int) : Nat → Config → Config → Prop
  | nil {c} : Fits lo hi c → Prefix lo hi 0 c c
  | more {n c f d q} :
      Fits lo hi c → instruction (output c) = some (d,q) →
      Prefix lo hi n (successor c d q) f → Prefix lo hi (n+1) c f

theorem Prefix.start {n : Nat} {c f : Config} (p : Prefix lo hi n c f) : Fits lo hi c := by
  cases p with
  | nil h | more h _ _ => exact h

theorem Prefix.finish {n : Nat} {c f : Config} (p : Prefix lo hi n c f) : Fits lo hi f := by
  induction p with
  | nil h => exact h
  | more _ _ _ ih => exact ih

theorem replay_prefix {n : Nat} {c f : Config} (p : Prefix lo hi n c f)
    (s : Store (Address lo hi)) (ready : bankMatches c.tape s) :
    ∃ clocks, n ≤ clocks ∧ clocks ≤ 1500*n ∧ ∃ t,
      Steps (signedWire lo hi) clocks (actualInlet c p.start) s
        (actualInlet f p.finish) t ∧ bankMatches f.tape t := by
  induction p generalizing s with
  | nil fit =>
    refine ⟨0,Nat.le_refl _,Nat.zero_le _,s,Steps.nil _ _,ready⟩
  | @more n c f d q fit kind rest ih =>
    obtain ⟨k,hk,hkmax,u,one,hu⟩ := signed_source_step c fit s ready
    simp only [kind] at one
    rw [routeMove_inside c fit d q rest.start] at one
    obtain ⟨l,hl,hlmax,t,many,ht⟩ := ih u hu
    exact ⟨k+l,by omega,by omega,t,Steps.append (Within.steps one) many,ht⟩

inductive TerminalSpec (lo hi : Int) (c : Config) : Stop → Prop
  | halt : instruction (output c) = none → TerminalSpec lo hi c .halt
  | left {q} : instruction (output c) = some (.left,q) → c.head = lo →
      TerminalSpec lo hi c .leftOverflow
  | right {q} : instruction (output c) = some (.right,q) → c.head = hi →
      TerminalSpec lo hi c .rightOverflow

theorem replay_terminal (c : Config) (fit : Fits lo hi c) (s : Store (Address lo hi))
    (ready : bankMatches c.tape s) (kind : TerminalSpec lo hi c stop) :
    ∃ k, 0 < k ∧ k ≤ 1500 ∧ ∃ t,
      Within (signedWire lo hi) ⟨c.head,fit⟩ k (actualInlet c fit) s
        (.terminal stop) t ∧ bankMatches (write c) t := by
  obtain ⟨k,hk,hkmax,t,walk,result⟩ := signed_source_step c fit s ready
  refine ⟨k,hk,hkmax,t,?_,result⟩
  cases kind with
  | halt h => simpa [h] using walk
  | @left q h edge =>
    have wh := signed_left_at_bound (⟨c.head,fit⟩ : Address lo hi) edge q.val
    simpa [h,routeMove,wh] using walk
  | @right q h edge =>
    have wh := signed_right_at_bound (⟨c.head,fit⟩ : Address lo hi) edge q.val
    simpa [h,routeMove,wh] using walk

theorem replay_to_terminal {n : Nat} {c f : Config} (p : Prefix lo hi n c f)
    (s : Store (Address lo hi)) (ready : bankMatches c.tape s)
    (stopSpec : TerminalSpec lo hi f haltOrTrap) :
    ∃ k, n+1 ≤ k ∧ k ≤ 1500*(n+1) ∧ ∃ t,
      Steps (signedWire lo hi) k (actualInlet c p.start) s (.terminal haltOrTrap) t ∧
      bankMatches (write f) t := by
  obtain ⟨l,hmin,hmax,u,many,hu⟩ := replay_prefix p s ready
  obtain ⟨k,hpos,hcap,t,one,ht⟩ := replay_terminal f p.finish u hu stopSpec
  exact ⟨l+k,by omega,by omega,t,Steps.append many (Within.steps one),ht⟩

#print axioms replay_prefix
#print axioms replay_to_terminal
end FixedNeighbor.SignedReplay
