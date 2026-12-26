import Carneiro.Partrec
import OneBarrelFixed

/-! The other FUN quantifier: use the *same* fixed interpreter line for every
    Mathlib program. Its finite initial inscription is justified by the
    actual finite support of Mathlib's ListBlank tape. -/
namespace Carneiro
open Turing
open FixedNeighbor FixedNeighbor.SignedReplay
open MarbleRelay.OneBarrel

private theorem blank_tail (l : ListBlank Bool) : ∃ r, ∀ k ≥ r, l.nth k = false := by
  refine l.induction_on fun xs => ?_
  refine ⟨xs.length, fun k hk => ?_⟩
  rw [ListBlank.nth_mk, List.getI_eq_default xs hk]
  rfl

/-- The finite-support hypothesis of the fixed UMC proof is established
    from Carneiro's actual Tape type, for any absolute placement. -/
theorem place_bounded {n : Nat} (c : TM0.Cfg Bool (Fin n)) (p : Int) :
    ∃ r, Cocke.Ordinary.Bounded (place c p) r := by
  obtain ⟨l, hl⟩ := blank_tail c.Tape.left
  obtain ⟨r, hr⟩ := blank_tail c.Tape.right
  refine ⟨max l r, fun j outside => ?_⟩
  change j < p - (max l r : Nat) ∨ p + (max l r : Nat) < j at outside
  change c.Tape.nth (j-p) = false
  have hL := Nat.le_max_left l r
  have hR := Nat.le_max_right l r
  cases hi : j-p with
  | ofNat k =>
    rw [Int.ofNat_eq_coe] at hi
    cases k with
    | zero => omega
    | succ k =>
      change c.Tape.right.nth k = false
      exact hr k (by omega)
  | negSucc k =>
    change c.Tape.left.nth k = false
    rw [Int.negSucc_eq] at hi
    exact hl k (by omega)

variable {n : Nat} [Inhabited (Fin n)]

theorem ordinary_stops_iff (M : TM0.Machine Bool (Fin n)) (c : TM0.Cfg Bool (Fin n)) (p : Int) :
    Seven.stops (compile M) (place c p) ↔ ∃ f, f ∈ Turing.eval (TM0.step M) c := by
  constructor
  · rintro ⟨j,u,path,halt⟩
    obtain ⟨f,_,hf⟩ := ordinary_to_source M c p u ((eval_iff_run _ _ _).mpr ⟨j,path,halt⟩)
    exact ⟨f,hf⟩
  · rintro ⟨f,hf⟩
    obtain ⟨u,_,hu⟩ := source_to_ordinary M c f p hf
    obtain ⟨j,path,halt⟩ := (eval_iff_run _ _ _).mp hu
    exact ⟨j,u,path,halt⟩

/-- Only the inscription depends on the source program and input. The wire
    argument is literally lineWire, not the program-specific Direct.board. -/
def fixedRun (M : TM0.Machine Bool (Fin n)) (c : TM0.Cfg Bool (Fin n))
    (p : Int) (r : Nat) (d : Nat → Delay Int MarbleRelay.Order) (k : Nat) :=
  run pair lineWire d k (ready (.inlet 0 13)
    (lineStore (Seven.loadMachine (compile M) (place c p) r).config.tape))

theorem fixed_halts_iff (M : TM0.Machine Bool (Fin n)) (c : TM0.Cfg Bool (Fin n))
    (p : Int) (r : Nat) (b : Cocke.Ordinary.Bounded (place c p) r)
    (d : Nat → Delay Int MarbleRelay.Order) :
    (∃ f, f ∈ Turing.eval (TM0.step M) c) ↔
      ∃ k x, fixedRun M c p r d k = some x ∧ x.pos = .terminal .halt := by
  have refines := MarbleRelay.OneBarrel.universal (compile M) d b
  have forward := refines.1
  change Seven.stops (compile M) (place c p) ↔
    (∃ y k x, fixedRun M c p r d k = some x ∧ x.pos = .terminal .halt ∧ lineRead x.bits = y)
    at forward
  rw [← ordinary_stops_iff]
  constructor
  · intro h
    obtain ⟨_,k,x,walk,exit,_⟩ := forward.mp h
    exact ⟨k,x,walk,exit⟩
  · rintro ⟨k,x,walk,exit⟩
    exact forward.mpr ⟨lineRead x.bits,k,x,walk,exit,rfl⟩

theorem fixed_progress_iff (M : TM0.Machine Bool (Fin n)) (c : TM0.Cfg Bool (Fin n))
    (p : Int) (r : Nat) (b : Cocke.Ordinary.Bounded (place c p) r)
    (d : Nat → Delay Int MarbleRelay.Order) :
    (¬ ∃ f, f ∈ Turing.eval (TM0.step M) c) ↔
      ∀ k, ∃ x, fixedRun M c p r d k = some x := by
  rw [← ordinary_stops_iff]
  exact (MarbleRelay.OneBarrel.universal (compile M) d b).2.2

/-- Exact decoded output of the *fixed* interpreter, preserving the
    independent Mathlib tape up to translation. Raw halt existence is
    checked separately above, so a decoder cannot conceal nontermination. -/
theorem fixed_decode_iff (M : TM0.Machine Bool (Fin n)) (c : TM0.Cfg Bool (Fin n))
    (p : Int) (r : Nat) (b : Cocke.Ordinary.Bounded (place c p) r)
    (d : Nat → Delay Int MarbleRelay.Order) (q : Cocke.Config (n+n)) :
    (∃ k x, fixedRun M c p r d k = some x ∧ x.pos = .terminal .halt ∧
      Seven.Decodes (lineRead x.bits) (Seven.report q)) ↔
    ∃ f u, f ∈ Turing.eval (TM0.step M) c ∧ Related f u ∧ Cocke.Ordinary.Matches u q := by
  have output := (MarbleRelay.OneBarrel.universal (compile M) d b).2.1 q
  change Seven.result (compile M) (place c p) q ↔
    ∃ y, (∃ k x, fixedRun M c p r d k = some x ∧ x.pos = .terminal .halt ∧
      lineRead x.bits = y) ∧ Seven.Decodes y (Seven.report q) at output
  constructor
  · rintro ⟨k,x,walk,exit,decoded⟩
    obtain ⟨j,u,path,halt,matched⟩ := output.mpr ⟨_,⟨k,x,walk,exit,rfl⟩,decoded⟩
    obtain ⟨f,rel,eval⟩ := ordinary_to_source M c p u
      ((eval_iff_run _ _ _).mpr ⟨j,path,halt⟩)
    exact ⟨f,u,eval,rel,matched⟩
  · rintro ⟨f,u,eval,rel,matched⟩
    -- The given u is a relative view, not necessarily the actual
    -- absolute terminal head. Use the actual run's final configuration.
    obtain ⟨u',rel',eval'⟩ := source_to_ordinary M c f p eval
    obtain ⟨j,path,halt⟩ := (eval_iff_run _ _ _).mp eval'
    obtain ⟨p',rfl⟩ := rel'
    obtain ⟨p0,rfl⟩ := rel
    have same : Cocke.Ordinary.Matches (place f p') q := by
      constructor
      · exact matched.1
      · intro i
        have eq : (p'+i)-p' = (p0+i)-p0 := by omega
        simpa only [place, eq] using matched.2 i
    obtain ⟨y,⟨k,x,walk,exit,tape⟩,decoded⟩ :=
      output.mp ⟨j,place f p',path,halt,same⟩
    exact ⟨k,x,walk,exit,tape ▸ decoded⟩

/-- A fixed interpreter is used for arbitrary Mathlib partial recursive
    functions. There is one lineWire; the existential P supplies the
    code/inscription, not a different interpreter. Initial finite support
    has no run-time or space restriction. -/
theorem partrec_fixed_universal {arity : Nat} {f : List.Vector Nat arity →. Nat}
    (h : _root_.Partrec f) :
    ∃ P : PartrecBridge f, ∀ (v : List.Vector Nat arity) (p : Int),
      let B := P.bridge.target
      let c := P.bridge.input .main (PartrecToTM2.trList v.1)
      letI : Inhabited (Fin B.n) := ⟨B.startLabel⟩
      ∃ r, Cocke.Ordinary.Bounded (place c p) r ∧
        ∀ d : Nat → Delay Int MarbleRelay.Order,
          ((∃ out, out ∈ f v) ↔
            ∃ k x, fixedRun B.table c p r d k = some x ∧ x.pos = .terminal .halt) ∧
          ((¬ ∃ out, out ∈ f v) ↔ ∀ k, ∃ x, fixedRun B.table c p r d k = some x) := by
  obtain ⟨P⟩ := partrec_bridge_exists (Nat.Partrec'.of_part h)
  refine ⟨P, fun v p => ?_⟩
  dsimp only
  let B := P.bridge.target
  let c := P.bridge.input .main (PartrecToTM2.trList v.1)
  letI : Inhabited (Fin B.n) := ⟨B.startLabel⟩
  obtain ⟨r,b⟩ := place_bounded c p
  have eq : (∃ out, out ∈ f v) ↔ ∃ u, u ∈ Turing.eval (TM0.step B.table) c := by
    letI := codeDefault P.code
    have source :
        (∃ g, g ∈ Turing.eval (TM2.step PartrecToTM2.tr) (PartrecToTM2.init P.code v.1)) ↔
          ∃ out, out ∈ f v := by
      rw [PartrecToTM2.tr_eval, P.correct v]
      constructor
      · rintro ⟨g,hg⟩
        obtain ⟨l,hl,_⟩ := (Part.mem_map_iff _).mp hg
        obtain ⟨out,hout,_⟩ := (Part.mem_map_iff _).mp hl
        exact ⟨out,hout⟩
      · rintro ⟨out,hout⟩
        exact ⟨PartrecToTM2.halt [out], (Part.mem_map_iff _).mpr
          ⟨[out], (Part.mem_map_iff _).mpr ⟨out,hout,rfl⟩,rfl⟩⟩
    have initial := P.bridge.initial .main (PartrecToTM2.trList v.1)
    change P.bridge.relate (@TM2.init K (fun _ => Symbol) Label Local
      (codeDefault P.code) inferInstance inferInstance .main (PartrecToTM2.trList v.1)) c at initial
    rw [code_init] at initial
    constructor
    · intro h
      obtain ⟨g,hg⟩ := source.mpr h
      obtain ⟨u,_,hu⟩ := Turing.tr_eval P.bridge.refinement initial hg
      exact ⟨u,hu⟩
    · rintro ⟨u,hu⟩
      obtain ⟨g,_,hg⟩ := Turing.tr_eval_rev P.bridge.refinement initial hu
      exact source.mp ⟨g,hg⟩
  refine ⟨r,b,fun d => ?_⟩
  exact ⟨eq.trans (fixed_halts_iff B.table c p r b d),
    (not_congr eq).trans (fixed_progress_iff B.table c p r b d)⟩

#print axioms place_bounded
#print axioms ordinary_stops_iff
#print axioms fixed_halts_iff
#print axioms fixed_progress_iff
#print axioms fixed_decode_iff
#print axioms partrec_fixed_universal
end Carneiro
