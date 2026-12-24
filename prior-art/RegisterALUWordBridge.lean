import RegisterALUWordNative

namespace MarbleCore.RegisterALUWord
open PriorArt Certificate Common RippleSeries

/-- Numeric operands are a mathematical view of an existing ready
physical list, ordered from least to most significant. A proof below
shows the views agree; no operation fills memory from these functions. -/
def fromLow (xs : List PairState) (second : Bool) : Operand :=
  fun i => let p := (xs[i]?).getD (false,false)
           if second then p.2 else p.1

theorem shift_fromLow (p : PairState) (xs : List PairState) (second : Bool) :
    shift (fromLow (p::xs) second) = fromLow xs second := by
  funext i
  rfl

theorem load_low (xs : List PairState) :
    load xs.length (fromLow xs false) (fromLow xs true) = encodePairs xs.reverse := by
  induction xs with
  | nil => rfl
  | cons p ps ih =>
    simp only [List.length_cons,load,shift_fromLow,ih, List.reverse_cons,
      encodePairs_append]
    rfl

theorem load_physical (xs : List PairState) :
    load xs.length (fromLow xs.reverse false) (fromLow xs.reverse true) = encodePairs xs := by
  simpa using load_low xs.reverse

/-- A real selected-bit R/W operation followed by one whole-word ADD
uses all actual retained bits from the finished first transaction.
Only the external cursor is relaunched at the declared ADD inlet.
This theorem makes explicit that the frame/view change is mathematical,
not a physical load or host copy. -/
theorem access_then_add (pre post : List PairState)
    (a b a' b' : Bool) (op : Cell) (e : Nat) (carry : Bool)
    (h : RegisterALU.result a b op = (a',b',e)) (ext : e < 8) :
    let w := pre.length+1+post.length
    let graph := wordCircuit w
    let initial : Config := ⟨externalEntry pre.length op,
      encodePairs pre ++ RegisterALU.pairReady a b ++ encodePairs post⟩
    let mid : Config := ⟨externalExit pre.length e,
      encodePairs pre ++ RegisterALU.pairReady a' b' ++ encodePairs post⟩
    let physical := pre ++ (a',b') :: post
    let A := fromLow physical.reverse false
    let B := fromLow physical.reverse true
    run (advance graph) (RegisterALU.visits a b op) initial = some mid ∧
    run (advance graph) (wordCost w A B carry) ⟨entryAdd w carry, mid.state⟩ =
      some ⟨.exit (finalCarry w A B carry).toNat,load w A (sumOperand w A B carry)⟩ := by
  dsimp only
  refine ⟨(external_first pre post a b a' b' op e h ext).result,?_⟩
  let phys := pre ++ (a',b') :: post
  have len : phys.length = pre.length+1+post.length := by simp [phys]; omega
  have store := load_physical phys
  rw [len] at store
  have frame : encodePairs phys =
      encodePairs pre ++ RegisterALU.pairReady a' b' ++ encodePairs post := by
    simp [phys,encodePairs,List.flatMap_append,List.append_assoc]
  rw [frame] at store
  change run (advance (wordCircuit (pre.length+1+post.length)))
    (wordCost (pre.length+1+post.length) (fromLow phys.reverse false) (fromLow phys.reverse true) carry)
    ⟨entryAdd (pre.length+1+post.length) carry,encodePairs pre ++ RegisterALU.pairReady a' b' ++ encodePairs post⟩ = _
  rw [←store]
  exact meter_runs (word_meter _ _ _ _ _)

#print axioms load_low
#print axioms load_physical
#print axioms access_then_add
end MarbleCore.RegisterALUWord
