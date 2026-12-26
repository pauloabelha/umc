import Carneiro.TM2
import Mathlib.Computability.TMToPartrec

/-! Mario Carneiro's actual partial-recursive function compiler, followed by
    the independent finite binary TM0 adapter and the UMC barrel proof. -/
namespace Carneiro
open Turing
open FixedNeighbor FixedNeighbor.SignedReplay

abbrev K := PartrecToTM2.K'
abbrev Symbol := PartrecToTM2.Γ'
abbrev Label := PartrecToTM2.Λ'
abbrev Local := Option Symbol

local instance : Fintype K :=
  Fintype.ofList [.main, .rev, .aux, .stack] (by intro k; cases k <;> simp)

/-- A program selects its initial label. It does not select it from the input. -/
def codeDefault (c : ToPartrec.Code) : Inhabited Label :=
  ⟨PartrecToTM2.trNormal c .halt⟩

abbrev CodeBridge (c : ToPartrec.Code) :=
  TM2Bridge PartrecToTM2.tr
    (@TM2.init K (fun _ => Symbol) Label Local (codeDefault c) inferInstance inferInstance)

theorem code_bridge_exists (c : ToPartrec.Code) : Nonempty (CodeBridge c) := by
  letI := codeDefault c
  exact tm2_bridge_exists PartrecToTM2.tr (PartrecToTM2.codeSupp c .halt)
    (PartrecToTM2.tr_supports c .halt)

/-- Confirm that Mathlib's general TM2 initializer, with the selected program
    label, is the very initializer used in its partial-recursion theorem. -/
theorem code_init (c : ToPartrec.Code) (v : List Nat) :
    @TM2.init K (fun _ => Symbol) Label Local (codeDefault c) inferInstance
      inferInstance .main (PartrecToTM2.trList v) = PartrecToTM2.init c v := by
  unfold TM2.init PartrecToTM2.init
  congr 1
  funext k
  cases k <;> rfl

theorem code_complete (c : ToPartrec.Code) (B : CodeBridge c)
    (v out : List Nat) (p : Int) (d : Schedule B.target.n) (h : out ∈ c.eval v) :
    ∃ f u j x, B.relate (PartrecToTM2.halt out) f ∧ Related f u ∧
      B.target.run (B.input .main (PartrecToTM2.trList v)) p d j = some x ∧
      x.pos = Direct.sink u ∧ x.bits = Direct.memory u.tape := by
  letI := codeDefault c
  have hh : PartrecToTM2.halt out ∈
      Turing.eval (TM2.step PartrecToTM2.tr) (PartrecToTM2.init c v) := by
    rw [PartrecToTM2.tr_eval]
    exact (Part.mem_map_iff _).mpr ⟨out,h,rfl⟩
  rw [← code_init] at hh
  exact B.complete .main (PartrecToTM2.trList v) _ p d hh

theorem code_sound (c : ToPartrec.Code) (B : CodeBridge c)
    (v : List Nat) (p : Int) (d : Schedule B.target.n)
    (z : Option (Int × Nat)) (s : MarbleStore B.target.n)
    (h : ∃ j x, B.target.run (B.input .main (PartrecToTM2.trList v)) p d j = some x ∧
      x.pos = .terminal z ∧ x.bits = s) :
    ∃ out f u, out ∈ c.eval v ∧ B.relate (PartrecToTM2.halt out) f ∧ Related f u ∧
      z = some (u.head, u.state.val) ∧ s = Direct.memory u.tape := by
  letI := codeDefault c
  obtain ⟨g,f,u,hg,rel,rel',endAt,bits⟩ :=
    B.sound .main (PartrecToTM2.trList v) p d z s h
  rw [code_init, PartrecToTM2.tr_eval] at hg
  obtain ⟨out,ho,rfl⟩ := (Part.mem_map_iff _).mp hg
  exact ⟨out,f,u,ho,rel,rel',endAt,bits⟩

theorem code_halts_iff (c : ToPartrec.Code) (B : CodeBridge c)
    (v : List Nat) (p : Int) (d : Schedule B.target.n) :
    (∃ out, out ∈ c.eval v) ↔
      ∃ j x z, B.target.run (B.input .main (PartrecToTM2.trList v)) p d j = some x ∧
        x.pos = .terminal z := by
  constructor
  · rintro ⟨out,h⟩
    obtain ⟨f,u,j,x,_,_,walk,endAt,_⟩ := code_complete c B v out p d h
    exact ⟨j,x,some (u.head, u.state.val),walk,endAt⟩
  · rintro ⟨j,x,z,walk,endAt⟩
    obtain ⟨out,_,_,hout,_,_,_,_⟩ := code_sound c B v p d z x.bits ⟨j,x,walk,endAt,rfl⟩
    exact ⟨out,hout⟩

/-- The final connection is to the independently defined Nat.Partrec'
    predicate, not to a new notion of universality. The program code,
    finite machine and all refinement data precede the universal input. -/
structure PartrecBridge {arity : Nat} (f : List.Vector Nat arity →. Nat) where
  code : ToPartrec.Code
  correct : ∀ v : List.Vector Nat arity, code.eval v.1 = (fun x => [x]) <$> f v
  bridge : CodeBridge code

theorem partrec_bridge_exists {arity : Nat} {f : List.Vector Nat arity →. Nat}
    (h : Nat.Partrec' f) : Nonempty (PartrecBridge f) := by
  obtain ⟨c,correct⟩ := ToPartrec.Code.exists_code h
  obtain ⟨B⟩ := code_bridge_exists c
  exact ⟨⟨c,correct,B⟩⟩

/-- Output-sensitive completeness for every arity-indexed partial recursive
    function, including its original independently specified value. -/
theorem PartrecBridge.complete {arity : Nat} {f : List.Vector Nat arity →. Nat}
    (P : PartrecBridge f) (v : List.Vector Nat arity) (out : Nat)
    (p : Int) (d : Schedule P.bridge.target.n) (h : out ∈ f v) :
    ∃ c u j x, P.bridge.relate (PartrecToTM2.halt [out]) c ∧ Related c u ∧
      P.bridge.target.run (P.bridge.input .main (PartrecToTM2.trList v.1)) p d j = some x ∧
      x.pos = Direct.sink u ∧ x.bits = Direct.memory u.tape := by
  apply code_complete P.code P.bridge v.1 [out] p d
  rw [P.correct v]
  exact (Part.mem_map_iff _).mpr ⟨out,h,rfl⟩

/-- Raw terminal reflection for the same compiled function and all schedules. -/
theorem PartrecBridge.sound {arity : Nat} {f : List.Vector Nat arity →. Nat}
    (P : PartrecBridge f) (v : List.Vector Nat arity)
    (p : Int) (d : Schedule P.bridge.target.n)
    (z : Option (Int × Nat)) (s : MarbleStore P.bridge.target.n)
    (h : ∃ j x, P.bridge.target.run (P.bridge.input .main (PartrecToTM2.trList v.1)) p d j =
      some x ∧ x.pos = .terminal z ∧ x.bits = s) :
    ∃ out c u, out ∈ f v ∧ P.bridge.relate (PartrecToTM2.halt [out]) c ∧ Related c u ∧
      z = some (u.head, u.state.val) ∧ s = Direct.memory u.tape := by
  obtain ⟨out,c,u,hout,rel,rel',endAt,bits⟩ := code_sound P.code P.bridge v.1 p d z s h
  rw [P.correct v] at hout
  obtain ⟨value,hvalue,rfl⟩ := (Part.mem_map_iff _).mp hout
  exact ⟨value,c,u,hvalue,rel,rel',endAt,bits⟩

theorem PartrecBridge.halts_iff {arity : Nat} {f : List.Vector Nat arity →. Nat}
    (P : PartrecBridge f) (v : List.Vector Nat arity) (p : Int) (d : Schedule P.bridge.target.n) :
    (∃ out, out ∈ f v) ↔
      ∃ j x z, P.bridge.target.run (P.bridge.input .main (PartrecToTM2.trList v.1)) p d j =
        some x ∧ x.pos = .terminal z := by
  constructor
  · rintro ⟨out,h⟩
    obtain ⟨c,u,j,x,_,_,walk,endAt,_⟩ := P.complete v out p d h
    exact ⟨j,x,some (u.head, u.state.val),walk,endAt⟩
  · rintro ⟨j,x,z,walk,endAt⟩
    obtain ⟨out,_,_,hout,_,_,_,_⟩ := P.sound v p d z x.bits ⟨j,x,walk,endAt,rfl⟩
    exact ⟨out,hout⟩

theorem PartrecBridge.progress_iff {arity : Nat} {f : List.Vector Nat arity →. Nat}
    (P : PartrecBridge f) (v : List.Vector Nat arity) (p : Int) (d : Schedule P.bridge.target.n) :
    (¬ ∃ out, out ∈ f v) ↔
      ∀ j, ∃ x, P.bridge.target.run (P.bridge.input .main (PartrecToTM2.trList v.1)) p d j = some x := by
  letI := codeDefault P.code
  have eq : (∃ g, g ∈ Turing.eval (TM2.step PartrecToTM2.tr)
      (@TM2.init K (fun _ => Symbol) Label Local (codeDefault P.code) inferInstance
        inferInstance .main (PartrecToTM2.trList v.1))) ↔ ∃ out, out ∈ f v := by
    rw [code_init, PartrecToTM2.tr_eval, P.correct v]
    constructor
    · rintro ⟨g,hg⟩
      obtain ⟨l,hl,_⟩ := (Part.mem_map_iff _).mp hg
      obtain ⟨out,hout,_⟩ := (Part.mem_map_iff _).mp hl
      exact ⟨out,hout⟩
    · rintro ⟨out,hout⟩
      refine ⟨PartrecToTM2.halt [out], (Part.mem_map_iff _).mpr ⟨[out], ?_, rfl⟩⟩
      exact (Part.mem_map_iff _).mpr ⟨out,hout,rfl⟩
  rw [← eq]
  exact P.bridge.progress_iff .main (PartrecToTM2.trList v.1) p d

/-- The public halting and liveness form of the connected universality theorem:
    choose the compiled function before all inputs and schedules. Concrete
    output soundness and completeness are the adjacent methods of P. -/
theorem partrec_universal {arity : Nat} {f : List.Vector Nat arity →. Nat}
    (h : _root_.Partrec f) :
    ∃ P : PartrecBridge f, ∀ (v : List.Vector Nat arity) (p : Int)
        (d : Schedule P.bridge.target.n),
      ((∃ out, out ∈ f v) ↔
        ∃ j x z, P.bridge.target.run (P.bridge.input .main (PartrecToTM2.trList v.1))
          p d j = some x ∧ x.pos = .terminal z) ∧
      ((¬ ∃ out, out ∈ f v) ↔
        ∀ j, ∃ x, P.bridge.target.run (P.bridge.input .main (PartrecToTM2.trList v.1))
          p d j = some x) := by
  obtain ⟨P⟩ := partrec_bridge_exists (Nat.Partrec'.of_part h)
  exact ⟨P, fun v p d => ⟨P.halts_iff v p d, P.progress_iff v p d⟩⟩

#print axioms PartrecBridge.progress_iff
#print axioms partrec_universal
#print axioms code_bridge_exists
#print axioms code_init
#print axioms code_complete
#print axioms code_sound
#print axioms code_halts_iff
#print axioms partrec_bridge_exists
#print axioms PartrecBridge.complete
#print axioms PartrecBridge.sound
#print axioms PartrecBridge.halts_iff
end Carneiro
