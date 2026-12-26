import RegisterLogicWord

namespace MarbleCore.RegisterLogicWord
open PriorArt Certificate Common HierarchicalReceipt RippleSeries RippleMeter

def externalEntry (k : Nat) (op : Cell) : Position :=
  shiftPos (208*k) (fun e => .exit e) (RegisterLogic.entry op)

def resultPort (e : Nat) : Nat := if e == 10 then 8 else e

theorem external_connect (k e : Nat) (h : e < 8 ∨ e = 10) :
    connect k e = externalExit k (resultPort e) := by
  rcases h with h|rfl
  · have ne : ¬ (e == 10) = true := by simp; omega
    simp [connect,resultPort,h,ne]
  · rfl

abbrev PairState := Bool × Bool
def encodePairs (xs : List PairState) : List Nat :=
  xs.flatMap (fun p => RegisterLogic.pairReady p.1 p.2)

@[simp] theorem encodePairs_length (xs : List PairState) :
    (encodePairs xs).length = 208*xs.length := by
  induction xs with
  | nil => rfl
  | cons p ps ih =>
    change (RegisterLogic.pairReady p.1 p.2 ++ encodePairs ps).length = _
    simp [RegisterLogic.pairReady_size,ih]
    omega

theorem encodePairs_append (a b : List PairState) :
    encodePairs (a++b) = encodePairs a ++ encodePairs b :=
  List.flatMap_append

theorem local_external_meter (a b a' b' : Bool) (op : Cell) (e : Nat)
    (h : RegisterLogic.result a b op = (a',b',e)) :
    meter RegisterLogic.circuit (RegisterLogic.visits a b op)
      (RegisterLogic.beginState a b op) =
      some ⟨⟨.exit e,RegisterLogic.pairReady a' b'⟩,
        RegisterLogic.perKind a b op, RegisterLogic.perKind a b op⟩ := by
  have z := local_meter a b op
  simpa [RegisterLogic.finishState,h] using z

/-- At any selected physical digit, all external non-carry operations
run on the same A/B pair in the word circuit, restore its marker bank,
and preserve every other digit's exact retained state. An induction
on the reversed suffix extends the actual unchanged high wires. -/
theorem external_meter_reverse (total : Nat) (pre suffixRev : List PairState)
    (a b a' b' : Bool) (op : Cell) (e : Nat)
    (h : RegisterLogic.result a b op = (a',b',e)) (ext : e < 8 ∨ e = 10) :
    let n := pre.length+1+suffixRev.length
    meter (wordAux total n) (RegisterLogic.visits a b op)
      ⟨externalEntry pre.length op,
        encodePairs pre ++ RegisterLogic.pairReady a b ++ encodePairs suffixRev.reverse⟩ =
      some ⟨⟨externalExit pre.length (resultPort e),
        encodePairs pre ++ RegisterLogic.pairReady a' b' ++ encodePairs suffixRev.reverse⟩,
        RegisterLogic.perKind a b op, RegisterLogic.perKind a b op⟩ := by
  dsimp only
  induction suffixRev with
  | nil =>
    let hi := wordAux total pre.length
    have len : (encodePairs pre).length = hi.sites.length := by simp [hi]
    have low := low_meter hi RegisterLogic.circuit (connect pre.length)
      (encodePairs pre) len _ _ _ (local_external_meter a b a' b' op e h)
    have st : liftLow hi (connect pre.length) (encodePairs pre) (RegisterLogic.beginState a b op) =
        ⟨externalEntry pre.length op,encodePairs pre ++ RegisterLogic.pairReady a b⟩ := by
      simp [liftLow,hi,externalEntry,RegisterLogic.beginState]
      cases op <;> rfl
    have fin : liftLow hi (connect pre.length) (encodePairs pre)
      ⟨.exit e,RegisterLogic.pairReady a' b'⟩ =
        ⟨externalExit pre.length (resultPort e),encodePairs pre ++ RegisterLogic.pairReady a' b'⟩ := by
      simp [liftLow,shiftPos,external_connect _ _ ext]
    rw [st] at low
    simpa [liftResult,liftLow,shiftPos,external_connect _ _ ext,hi,wordAux,encodePairs] using low
  | cons p ps ih =>
    let n := pre.length+1+ps.length
    let hi := wordAux total n
    let extra := RegisterLogic.pairReady p.1 p.2
    let s : Config := ⟨externalEntry pre.length op,
      encodePairs pre ++ RegisterLogic.pairReady a b ++ encodePairs ps.reverse⟩
    let f : Config := ⟨externalExit pre.length (resultPort e),
      encodePairs pre ++ RegisterLogic.pairReady a' b' ++ encodePairs ps.reverse⟩
    have len : s.state.length = hi.sites.length := by
      simp [s,hi,n,RegisterLogic.pairReady_size]
      omega
    have high := high_meter hi RegisterLogic.circuit (connect n) extra _ s _ len ih
    have nEq : pre.length+1+(p::ps).length = n+1 := by simp [n,Nat.add_assoc]
    rw [nEq]
    simpa [hi,n,extra,s,f,liftResult,liftHigh,wordAux,List.reverse_cons,encodePairs_append,
      encodePairs,List.append_assoc] using high

theorem external_meter (total : Nat) (pre post : List PairState)
    (a b a' b' : Bool) (op : Cell) (e : Nat)
    (h : RegisterLogic.result a b op = (a',b',e)) (ext : e < 8 ∨ e = 10) :
    let n := pre.length+1+post.length
    meter (wordAux total n) (RegisterLogic.visits a b op)
      ⟨externalEntry pre.length op,
        encodePairs pre ++ RegisterLogic.pairReady a b ++ encodePairs post⟩ =
      some ⟨⟨externalExit pre.length (resultPort e),
        encodePairs pre ++ RegisterLogic.pairReady a' b' ++ encodePairs post⟩,
        RegisterLogic.perKind a b op, RegisterLogic.perKind a b op⟩ := by
  simpa using external_meter_reverse total pre post.reverse a b a' b' op e h ext

/-- Explicitly state the first-positive external completion and untouched
frame for all externally supported R/W and logic ports of the word, not just arithmetic. -/
theorem external_first (pre post : List PairState)
    (a b a' b' : Bool) (op : Cell) (e : Nat)
    (h : RegisterLogic.result a b op = (a',b',e)) (ext : e < 8 ∨ e = 10) :
    let n := pre.length+1+post.length
    FirstExit (advance (wordCircuit n)) (fun s => ready s = true)
      ⟨externalEntry pre.length op,
        encodePairs pre ++ RegisterLogic.pairReady a b ++ encodePairs post⟩
      ⟨externalExit pre.length (resultPort e),
        encodePairs pre ++ RegisterLogic.pairReady a' b' ++ encodePairs post⟩
      (RegisterLogic.visits a b op) := by
  dsimp only
  apply run_first _ (RegisterALUWord.meter_runs (external_meter _ pre post a b a' b' op e h ext)) rfl
  cases a <;> cases b <;> cases op <;> decide

#print axioms external_meter_reverse
#print axioms external_meter
#print axioms external_first
end MarbleCore.RegisterLogicWord
