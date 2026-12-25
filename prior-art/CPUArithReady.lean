import CPUArith
import Marbly8Canonical

namespace MarbleCore.CPUArith
open PriorArt Certificate FullImportCheck
open MarbleCore.Marbly8Canonical MarbleCore.Marbly8Checked MarbleCore.RegisterFlagWord

def arithPlan : Nat → Nat → List Source
  | 0,_ => []
  | n+1,k => arithPlan n (k+1) ++ cellPlan (.reg .a k) ++ cellPlan (.reg .b k) ++
      RegisterFlagLogicData.markerReady.map Source.literal

def operandFrom (x : Nat) (i : Nat) : Bool := bit x i == 1

theorem bit_bool (x i : Nat) : (operandFrom x i).toNat=bit x i := by
  unfold operandFrom MarbleCore.Marbly8Checked.bit
  have h : (x / 2^i)%2 < 2 := Nat.mod_lt _ (by decide)
  have h2 : (x / 2^i)%2=0 ∨ (x / 2^i)%2=1 := by omega
  rcases h2 with h2|h2 <;> simp [h2]

theorem arith_plan_map (n k : Nat) (rom : Array Word) (s : State) :
    (arithPlan n k).map (evaluate rom s) =
    load n (fun i => operandFrom s.a (k+i)) (fun i => operandFrom s.b (k+i)) := by
  induction n generalizing k with
  | zero => rfl
  | succ n ih =>
    have h : (fun i => operandFrom s.a (k+1+i)) = shift (fun i => operandFrom s.a (k+i)) := by
      funext i; simp only [shift]; congr 1; omega
    have h' : (fun i => operandFrom s.b (k+1+i)) = shift (fun i => operandFrom s.b (k+i)) := by
      funext i; simp only [shift]; congr 1; omega
    simp only [arithPlan,List.map_append,ih,h,h',load]
    have a : (cellPlan (.reg .a k)).map (evaluate rom s)=RegisterCell.readyState (operandFrom s.a k) := by
      simp [cellPlan,evaluate,RegisterCell.readyState,RegisterCell.bit,←bit_bool]
    have b : (cellPlan (.reg .b k)).map (evaluate rom s)=RegisterCell.readyState (operandFrom s.b k) := by
      simp [cellPlan,evaluate,RegisterCell.readyState,RegisterCell.bit,←bit_bool]
    rw [a,b]
    simp only [RegisterFlagLogic.pairReady, Nat.add_zero,List.map_map, Function.comp_def,evaluate,List.append_assoc]; simp

def arithReadyCheck (l : Layout) (q : Projection) : Bool :=
  sliceCheck (plan l) 0 (arithPlan 8 0) &&
  sliceCheck (plan l) q.add.base ((ReadMarker.store 16 none ++ ReadMarker.store 16 none).map Source.literal) &&
  sliceCheck (plan l) q.sub.base ((ReadMarker.store 16 none ++ ReadMarker.store 16 none).map Source.literal)

theorem arith_ready (l : Layout) (q : Projection) (ready : arithReadyCheck l q=true)
    (sub : Bool) (rom : Array Word) (s : State) :
      (canonical l rom s).toList.take (arithPlan 8 0).length =
        load 8 (operandFrom s.a) (operandFrom s.b) ∧
      ((canonical l rom s).toList.drop (group q sub).base).take 192 =
        ReadMarker.store 16 none ++ ReadMarker.store 16 none := by
  simp only [arithReadyCheck,Bool.and_eq_true] at ready
  have a := slice_sound ready.1.1 rom s
  constructor
  · simpa [arith_plan_map] using a
  · cases sub
    · have b := slice_sound ready.1.2 rom s
      simpa [group,List.map_map,Function.comp_def,evaluate,ReadMarker.store_length] using b
    · have b := slice_sound ready.2 rom s
      simpa [group,List.map_map,Function.comp_def,evaluate,ReadMarker.store_length] using b

#print axioms arith_plan_map
#print axioms arith_ready
end MarbleCore.CPUArith
