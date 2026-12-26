import Carneiro.FiniteSupport
import Mathlib.Computability.TuringMachine

/-!
# Compose the independent Mathlib compiler chain

TM2 → TM1 → binary TM1 → binary TM0 are Carneiro's original checked
refinements. Only finite reindexing and the UMC interface are new here.
-/
namespace Carneiro
open Turing
open FixedNeighbor FixedNeighbor.SignedReplay
open MarbleRelay.OneBarrel

/-- Compose two actual Mathlib refinement relations. -/
theorem respects_comp {A B C : Type*} {f : A → Option A} {g : B → Option B}
    {h : C → Option C} {R : A → B → Prop} {S : B → C → Prop}
    (ab : Respects f g R) (bc : Respects g h S) :
    Respects f h (fun a c => ∃ b, R a b ∧ S b c) := by
  rintro a c ⟨b,hab,hbc⟩
  have e := ab hab
  cases z : f a with
  | none =>
    rw [z] at e
    have t := bc hbc
    rw [e] at t
    simpa [z] using t
  | some a' =>
    rw [z] at e
    obtain ⟨b',r,bs⟩ := e
    obtain ⟨c',s,cs⟩ := Turing.tr_reaches₁ bc hbc bs
    exact ⟨c', ⟨b',r,s⟩, cs⟩

/-- A finite binary TM0 table and concrete start-state inhabitance. -/
structure BinaryTarget where
  n : Nat
  startLabel : Fin n
  table : Fin n → Bool → Option (Fin n × TM0.Stmt Bool)

def BinaryTarget.next (b : BinaryTarget) :=
  @TM0.step Bool (Fin b.n) ⟨b.startLabel⟩ inferInstance b.table

def BinaryTarget.run (b : BinaryTarget) (c : TM0.Cfg Bool (Fin b.n))
    (p : Int) (d : Schedule b.n) (k : Nat) :=
  @marbleRun b.n ⟨b.startLabel⟩ b.table c p d k

variable {K : Type*} {Γ : K → Type*} {L : Type*} {σ : Type*}
variable [DecidableEq K]

/-- The target table is selected before any input, along with actual
    Mathlib configuration relations and their initial-state proof. -/
structure TM2Bridge (M : L → TM2.Stmt Γ L σ)
    (sourceInit : (k : K) → List (Γ k) → TM2.Cfg Γ L σ) where
  target : BinaryTarget
  input : (k : K) → List (Γ k) → TM0.Cfg Bool (Fin target.n)
  relate : TM2.Cfg Γ L σ → TM0.Cfg Bool (Fin target.n) → Prop
  refinement : Respects (TM2.step M) target.next relate
  initial : ∀ k v, relate (sourceInit k v) (input k v)

/-- Existence of a single compiled table per effectively finite TM2 program,
    independent of its input. No opaque universality premise is introduced. -/
theorem tm2_bridge_exists [Inhabited L] [Inhabited σ] [Fintype K] [∀ k, Fintype (Γ k)] [Fintype σ]
    (M : L → TM2.Stmt Γ L σ) (S : Finset L) (support : TM2.Supports M S) :
    Nonempty (TM2Bridge M (fun k v => TM2.init k v)) := by
  classical
  obtain ⟨w,enc,dec,blank,codec⟩ := TM1to1.exists_enc_dec (Γ := TM2to1.Γ' K Γ)
  let m1 := TM2to1.tr M
  let mB := TM1to1.tr enc dec m1
  let m0 := TM1to0.tr mB
  let S1 := TM2to1.trSupp M S
  let SB := TM1to1.trSupp m1 S1
  let S0 := TM1to0.trStmts mB SB
  have h1 : TM1.Supports m1 S1 := TM2to1.tr_supports M support
  have hB : TM1.Supports mB SB := TM1to1.tr_supports enc dec m1 h1
  have h0 : TM0.Supports m0 (↑S0 : Set _) := TM1to0.tr_supports mB hB
  let N := finiteNumbering S0 h0.1
  letI : Inhabited (Fin (Fintype.card ↥S0)) := ⟨N.encode default⟩
  let b : BinaryTarget := ⟨Fintype.card ↥S0, N.encode default, restricted m0 N⟩
  let initial1 := fun k (v : List (Γ k)) => TM1.init (Λ := TM2to1.Λ' K Γ L σ)
      (σ := σ) (TM2to1.trInit k v)
  let initialB := fun k (v : List (Γ k)) => TM1to1.trCfg enc blank (initial1 k v)
  let initial0 := fun k (v : List (Γ k)) => TM1to0.trCfg mB (initialB k v)
  have r12 := TM2to1.tr_respects M
  have r23 := TM1to1.tr_respects dec m1 (enc0 := blank) codec
  have r34 := TM1to0.tr_respects mB
  have r45 := finite_respects m0 N h0
  let R := fun a e => ∃ c1 cB c0, TM2to1.TrCfg a c1 ∧
      TM1to1.trCfg enc blank c1 = cB ∧ TM1to0.trCfg mB cB = c0 ∧
      c0.q ∈ (↑S0 : Set _) ∧ reindex N c0 = e
  have comp := respects_comp (respects_comp (respects_comp r12 r23) r34) r45
  have r : Respects (TM2.step M) b.next R := by
    apply (show (fun a e => ∃ c0, (∃ cB, (∃ c1, TM2to1.TrCfg a c1 ∧
        TM1to1.trCfg enc blank c1 = cB) ∧ TM1to0.trCfg mB cB = c0) ∧
        c0.q ∈ (↑S0 : Set _) ∧ reindex N c0 = e) = R by
      funext a e
      apply propext
      constructor
      · rintro ⟨c0,⟨cB,⟨c1,h,h'⟩,h''⟩,hc,he⟩
        exact ⟨c1,cB,c0,h,h',h'',hc,he⟩
      · rintro ⟨c1,cB,c0,h,h',h'',hc,he⟩
        exact ⟨c0,⟨cB,⟨c1,h,h'⟩,h''⟩,hc,he⟩) ▸ comp
  refine ⟨⟨b, fun k v => reindex N (initial0 k v), R, r, ?_⟩⟩
  intro k v
  refine ⟨initial1 k v, initialB k v, initial0 k v,
    TM2to1.trCfg_init k v, rfl, rfl, ?_, rfl⟩
  change (initial0 k v).q ∈ (↑S0 : Set _)
  have hd : (initial0 k v).q = default := rfl
  exact hd ▸ h0.1

/-- Every actual Mathlib TM2 result is realized down to the native barrel
    network, with the composed configuration relation and entire tape. -/
theorem TM2Bridge.complete {M : L → TM2.Stmt Γ L σ}
    {sourceInit : (k : K) → List (Γ k) → TM2.Cfg Γ L σ} (B : TM2Bridge M sourceInit)
    (k : K) (v : List (Γ k)) (f : TM2.Cfg Γ L σ) (p : Int)
    (d : Schedule B.target.n) (h : f ∈ Turing.eval (TM2.step M) (sourceInit k v)) :
    ∃ c u j x, B.relate f c ∧ Related c u ∧
      BinaryTarget.run B.target (B.input k v) p d j = some x ∧
      x.pos = Direct.sink u ∧ x.bits = Direct.memory u.tape := by
  letI : Inhabited (Fin B.target.n) := ⟨B.target.startLabel⟩
  obtain ⟨c,rel,hc⟩ := Turing.tr_eval B.refinement (B.initial k v) h
  obtain ⟨u,j,x,ru,walk,out,bits⟩ := barrel_complete B.target.table (B.input k v) c p d hc
  exact ⟨c,u,j,x,rel,ru,walk,out,bits⟩

/-- Every raw terminal corresponds back to a real Mathlib result. -/
theorem TM2Bridge.sound {M : L → TM2.Stmt Γ L σ}
    {sourceInit : (k : K) → List (Γ k) → TM2.Cfg Γ L σ} (B : TM2Bridge M sourceInit)
    (k : K) (v : List (Γ k)) (p : Int) (d : Schedule B.target.n)
    (z : Option (Int × Nat)) (s : MarbleStore B.target.n)
    (h : ∃ j x, B.target.run (B.input k v) p d j = some x ∧
      x.pos = .terminal z ∧ x.bits = s) :
    ∃ f c u, f ∈ Turing.eval (TM2.step M) (sourceInit k v) ∧
      B.relate f c ∧ Related c u ∧
      z = some (u.head, u.state.val) ∧ s = Direct.memory u.tape := by
  letI : Inhabited (Fin B.target.n) := ⟨B.target.startLabel⟩
  obtain ⟨c,u,hc,rel,out,bits⟩ := barrel_sound B.target.table (B.input k v) p d z s h
  obtain ⟨f,rf,hf⟩ := Turing.tr_eval_rev B.refinement (B.initial k v) hc
  exact ⟨f,c,u,hf,rf,rel,out,bits⟩

theorem TM2Bridge.halts_iff {M : L → TM2.Stmt Γ L σ}
    {sourceInit : (k : K) → List (Γ k) → TM2.Cfg Γ L σ} (B : TM2Bridge M sourceInit)
    (k : K) (v : List (Γ k)) (p : Int) (d : Schedule B.target.n) :
    (∃ f, f ∈ Turing.eval (TM2.step M) (sourceInit k v)) ↔
      ∃ j x z, B.target.run (B.input k v) p d j = some x ∧ x.pos = .terminal z := by
  constructor
  · rintro ⟨f,h⟩
    obtain ⟨c,u,j,x,_,_,walk,out,_⟩ := B.complete k v f p d h
    exact ⟨j,x,some (u.head, u.state.val),walk,out⟩
  · rintro ⟨j,x,z,walk,out⟩
    obtain ⟨f,_,_,hf,_,_,_,_⟩ := B.sound k v p d z x.bits ⟨j,x,walk,out,rfl⟩
    exact ⟨f,hf⟩

theorem TM2Bridge.progress_iff {M : L → TM2.Stmt Γ L σ}
    {sourceInit : (k : K) → List (Γ k) → TM2.Cfg Γ L σ} (B : TM2Bridge M sourceInit)
    (k : K) (v : List (Γ k)) (p : Int) (d : Schedule B.target.n) :
    (¬ ∃ f, f ∈ Turing.eval (TM2.step M) (sourceInit k v)) ↔
      ∀ j, ∃ x, B.target.run (B.input k v) p d j = some x := by
  letI : Inhabited (Fin B.target.n) := ⟨B.target.startLabel⟩
  have halts : (∃ f, f ∈ Turing.eval (TM2.step M) (sourceInit k v)) ↔
      ∃ u, u ∈ Turing.eval (TM0.step B.target.table) (B.input k v) := by
    constructor
    · rintro ⟨f,h⟩
      obtain ⟨u,_,hu⟩ := Turing.tr_eval B.refinement (B.initial k v) h
      exact ⟨u,hu⟩
    · rintro ⟨u,h⟩
      obtain ⟨f,_,hf⟩ := Turing.tr_eval_rev B.refinement (B.initial k v) h
      exact ⟨f,hf⟩
  rw [halts]
  exact barrel_progress_iff B.target.table (B.input k v) p d

#print axioms TM2Bridge.progress_iff
#print axioms respects_comp
#print axioms tm2_bridge_exists
#print axioms TM2Bridge.complete
#print axioms TM2Bridge.sound
#print axioms TM2Bridge.halts_iff
end Carneiro
