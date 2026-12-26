import RegisterFlagWord

set_option maxRecDepth 60000
set_option maxHeartbeats 0
namespace MarbleCore.RegisterFlagWord
open PriorArt Certificate Common HierarchicalReceipt RippleSeries RippleMeter BidirectionalSeries

def externalEntry (k : Nat) (op : Cell) : Position :=
  shiftPos (364*k) (fun e => .exit e) (RegisterFlagLogic.entry op)

theorem external_connect (k e : Nat) (h : e < 8) :
    connect k e = externalExit k e := by simp [connect,h]

abbrev PairState := Bool × Bool
def encodePairs (xs : List PairState) : List Nat :=
  xs.flatMap (fun p => RegisterFlagLogic.pairReady p.1 p.2)

@[simp] theorem encodePairs_length (xs : List PairState) :
    (encodePairs xs).length = 364*xs.length := by
  induction xs with
  | nil => rfl
  | cons p ps ih =>
    change (RegisterFlagLogic.pairReady p.1 p.2 ++ encodePairs ps).length = _
    simp [RegisterFlagLogic.pairReady_size,ih]
    omega

theorem encodePairs_append (a b : List PairState) :
    encodePairs (a++b) = encodePairs a ++ encodePairs b :=
  List.flatMap_append

theorem local_external_meter (a b a' b' : Bool) (op : Cell) (e : Nat)
    (h : RegisterFlagLogic.result a b op = (a',b',e)) :
    meter RegisterFlagLogic.circuit (RegisterFlagLogic.visits a b op)
      (RegisterFlagLogic.beginState a b op) =
      some ⟨⟨.exit e,RegisterFlagLogic.pairReady a' b'⟩,
        RegisterFlagLogic.perKind a b op, RegisterFlagLogic.perKind a b op⟩ := by
  have z := local_meter a b op
  simpa [RegisterFlagLogic.finishState,h] using z

/-- At any selected physical digit, all external R/W operations
run on the same A/B pair in the word circuit, restore its marker bank,
and preserve every other digit's exact retained state. An induction
on the reversed suffix extends the actual unchanged high wires. -/
theorem external_meter_reverse (total : Nat) (pre suffixRev : List PairState)
    (a b a' b' : Bool) (op : Cell) (e : Nat)
    (h : RegisterFlagLogic.result a b op = (a',b',e)) (ext : e < 8) :
    let n := pre.length+1+suffixRev.length
    meter (wordAux total n) (RegisterFlagLogic.visits a b op)
      ⟨externalEntry pre.length op,
        encodePairs pre ++ RegisterFlagLogic.pairReady a b ++ encodePairs suffixRev.reverse⟩ =
      some ⟨⟨externalExit pre.length e,
        encodePairs pre ++ RegisterFlagLogic.pairReady a' b' ++ encodePairs suffixRev.reverse⟩,
        RegisterFlagLogic.perKind a b op, RegisterFlagLogic.perKind a b op⟩ := by
  dsimp only
  induction suffixRev with
  | nil =>
    let hi := wordAux total pre.length
    have len : (encodePairs pre).length = hi.sites.length := by simp [hi]
    have low := both_low_meter hi RegisterFlagLogic.circuit (rightConnect pre.length) (connect pre.length)
      (encodePairs pre) _ _ _ len (local_external_meter a b a' b' op e h)
    have st : liftLow (remap hi (rightConnect pre.length)) (connect pre.length) (encodePairs pre) (RegisterFlagLogic.beginState a b op) =
        ⟨externalEntry pre.length op,encodePairs pre ++ RegisterFlagLogic.pairReady a b⟩ := by
      simp [liftLow,hi,externalEntry,RegisterFlagLogic.beginState]
      cases op <;> rfl
    have fin : liftLow (remap hi (rightConnect pre.length)) (connect pre.length) (encodePairs pre)
      ⟨.exit e,RegisterFlagLogic.pairReady a' b'⟩ =
        ⟨externalExit pre.length e,encodePairs pre ++ RegisterFlagLogic.pairReady a' b'⟩ := by
      simp [liftLow,shiftPos,external_connect _ _ ext]
    rw [st] at low
    simpa [liftResult,liftLow,shiftPos,external_connect _ _ ext,hi,wordAux,encodePairs] using low
  | cons p ps ih =>
    let n := pre.length+1+ps.length
    let hi := wordAux total n
    let extra := RegisterFlagLogic.pairReady p.1 p.2
    let s : Config := ⟨externalEntry pre.length op,
      encodePairs pre ++ RegisterFlagLogic.pairReady a b ++ encodePairs ps.reverse⟩
    let f : Config := ⟨externalExit pre.length e,
      encodePairs pre ++ RegisterFlagLogic.pairReady a' b' ++ encodePairs ps.reverse⟩
    have len : s.state.length = hi.sites.length := by
      simp [s,hi,n,RegisterFlagLogic.pairReady_size]
      omega
    have high := both_high_meter hi RegisterFlagLogic.circuit (rightConnect n) (connect n) extra _ s _ len ih
    have nEq : pre.length+1+(p::ps).length = n+1 := by simp [n,Nat.add_assoc]
    rw [nEq]
    have extExit : rightConnect n (16+8*pre.length+e) = .exit (16+8*pre.length+e) := by
      have h13 : 16+8*pre.length+e ≠ 13 := by omega
      have h14 : 16+8*pre.length+e ≠ 14 := by omega
      simp [rightConnect,h13,h14]
    have startEq : liftBothHigh hi (rightConnect n) extra s =
      ⟨externalEntry pre.length op, s.state ++ extra⟩ := by
      cases op <;> simp [s,externalEntry,liftBothHigh,liftHigh,liftRemap,liftLow,
        shiftPos,RegisterFlagLogic.entry,RegisterFlagLogic.opCode,RegisterFlagLogic.entryMap,
        RegisterFlagLogic.positionCode]
    have finishEq : liftBothHigh hi (rightConnect n) extra f =
      ⟨externalExit pre.length e, f.state ++ extra⟩ := by
      simp [f,externalExit,liftBothHigh,liftHigh,liftRemap,liftLow,shiftPos,extExit]
    simp only [liftResult] at high
    rw [startEq,finishEq] at high
    simpa [hi,n,extra,s,f,wordAux,List.reverse_cons,encodePairs_append,
      encodePairs,List.append_assoc] using high

theorem external_meter (total : Nat) (pre post : List PairState)
    (a b a' b' : Bool) (op : Cell) (e : Nat)
    (h : RegisterFlagLogic.result a b op = (a',b',e)) (ext : e < 8) :
    let n := pre.length+1+post.length
    meter (wordAux total n) (RegisterFlagLogic.visits a b op)
      ⟨externalEntry pre.length op,
        encodePairs pre ++ RegisterFlagLogic.pairReady a b ++ encodePairs post⟩ =
      some ⟨⟨externalExit pre.length e,
        encodePairs pre ++ RegisterFlagLogic.pairReady a' b' ++ encodePairs post⟩,
        RegisterFlagLogic.perKind a b op, RegisterFlagLogic.perKind a b op⟩ := by
  simpa using external_meter_reverse total pre post.reverse a b a' b' op e h ext

/-- Explicitly state the first-positive external completion and untouched
frame for all externally supported R/W ports of the word, not just arithmetic. -/
theorem external_first (pre post : List PairState)
    (a b a' b' : Bool) (op : Cell) (e : Nat)
    (h : RegisterFlagLogic.result a b op = (a',b',e)) (ext : e < 8) :
    let n := pre.length+1+post.length
    FirstExit (advance (wordCircuit n)) (fun s => ready s = true)
      ⟨externalEntry pre.length op,
        encodePairs pre ++ RegisterFlagLogic.pairReady a b ++ encodePairs post⟩
      ⟨externalExit pre.length e,
        encodePairs pre ++ RegisterFlagLogic.pairReady a' b' ++ encodePairs post⟩
      (RegisterFlagLogic.visits a b op) := by
  dsimp only
  apply run_first _ (RegisterALUWord.meter_runs (external_meter _ pre post a b a' b' op e h ext)) rfl
  cases a <;> cases b <;> cases op <;> decide

#print axioms external_meter_reverse
#print axioms external_meter
#print axioms external_first
end MarbleCore.RegisterFlagWord
