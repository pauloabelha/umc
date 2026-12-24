import RegisterALUWord

namespace MarbleCore.RegisterALUWord
open PriorArt Certificate Common HierarchicalReceipt RippleSeries RippleMeter

abbrev PairState := Bool × Bool
def encodePairs (xs : List PairState) : List Nat :=
  xs.flatMap (fun p => RegisterALU.pairReady p.1 p.2)

@[simp] theorem encodePairs_length (xs : List PairState) :
    (encodePairs xs).length = 108*xs.length := by
  induction xs with
  | nil => rfl
  | cons p ps ih =>
    change (RegisterALU.pairReady p.1 p.2 ++ encodePairs ps).length = _
    simp [RegisterALU.pairReady_size,ih]
    omega

theorem encodePairs_append (a b : List PairState) :
    encodePairs (a++b) = encodePairs a ++ encodePairs b :=
  List.flatMap_append

theorem local_external_meter (a b a' b' : Bool) (op : Cell) (e : Nat)
    (h : RegisterALU.result a b op = (a',b',e)) :
    meter RegisterALU.circuit (RegisterALU.visits a b op)
      (RegisterALU.beginState a b op) =
      some ⟨⟨.exit e,RegisterALU.pairReady a' b'⟩,
        RegisterALU.perKind a b op, RegisterALU.perKind a b op⟩ := by
  have z := local_meter a b op
  simpa [RegisterALU.finishState,h] using z

/-- At any selected physical digit, all external non-ADD operations
run on the same A/B pair in the word circuit, restore its marker bank,
and preserve every other digit's exact retained state. An induction
on the reversed suffix extends the actual unchanged high wires. -/
theorem external_meter_reverse (total : Nat) (pre suffixRev : List PairState)
    (a b a' b' : Bool) (op : Cell) (e : Nat)
    (h : RegisterALU.result a b op = (a',b',e)) (ext : e < 8) :
    let n := pre.length+1+suffixRev.length
    meter (wordAux total n) (RegisterALU.visits a b op)
      ⟨externalEntry pre.length op,
        encodePairs pre ++ RegisterALU.pairReady a b ++ encodePairs suffixRev.reverse⟩ =
      some ⟨⟨externalExit pre.length e,
        encodePairs pre ++ RegisterALU.pairReady a' b' ++ encodePairs suffixRev.reverse⟩,
        RegisterALU.perKind a b op, RegisterALU.perKind a b op⟩ := by
  dsimp only
  induction suffixRev with
  | nil =>
    let hi := wordAux total pre.length
    have len : (encodePairs pre).length = hi.sites.length := by simp [hi]
    have low := low_meter hi RegisterALU.circuit (connect pre.length)
      (encodePairs pre) len _ _ _ (local_external_meter a b a' b' op e h)
    have st : liftLow hi (connect pre.length) (encodePairs pre) (RegisterALU.beginState a b op) =
        ⟨externalEntry pre.length op,encodePairs pre ++ RegisterALU.pairReady a b⟩ := by
      simp [liftLow,hi,externalEntry,RegisterALU.beginState]
      cases op <;> rfl
    have fin : liftLow hi (connect pre.length) (encodePairs pre)
      ⟨.exit e,RegisterALU.pairReady a' b'⟩ =
        ⟨externalExit pre.length e,encodePairs pre ++ RegisterALU.pairReady a' b'⟩ := by
      simp [liftLow,shiftPos,connect,ext]
    rw [st] at low
    simpa [liftResult,liftLow,shiftPos,connect,ext,hi,wordAux,encodePairs] using low
  | cons p ps ih =>
    let n := pre.length+1+ps.length
    let hi := wordAux total n
    let extra := RegisterALU.pairReady p.1 p.2
    let s : Config := ⟨externalEntry pre.length op,
      encodePairs pre ++ RegisterALU.pairReady a b ++ encodePairs ps.reverse⟩
    let f : Config := ⟨externalExit pre.length e,
      encodePairs pre ++ RegisterALU.pairReady a' b' ++ encodePairs ps.reverse⟩
    have len : s.state.length = hi.sites.length := by
      simp [s,hi,n,RegisterALU.pairReady_size]
      omega
    have high := high_meter hi RegisterALU.circuit (connect n) extra _ s _ len ih
    have nEq : pre.length+1+(p::ps).length = n+1 := by simp [n,Nat.add_assoc]
    rw [nEq]
    simpa [hi,n,extra,s,f,liftResult,liftHigh,wordAux,List.reverse_cons,encodePairs_append,
      encodePairs,List.append_assoc] using high

theorem external_meter (total : Nat) (pre post : List PairState)
    (a b a' b' : Bool) (op : Cell) (e : Nat)
    (h : RegisterALU.result a b op = (a',b',e)) (ext : e < 8) :
    let n := pre.length+1+post.length
    meter (wordAux total n) (RegisterALU.visits a b op)
      ⟨externalEntry pre.length op,
        encodePairs pre ++ RegisterALU.pairReady a b ++ encodePairs post⟩ =
      some ⟨⟨externalExit pre.length e,
        encodePairs pre ++ RegisterALU.pairReady a' b' ++ encodePairs post⟩,
        RegisterALU.perKind a b op, RegisterALU.perKind a b op⟩ := by
  simpa using external_meter_reverse total pre post.reverse a b a' b' op e h ext

/-- Explicitly state the first-positive external completion and untouched
frame for all externally supported R/W ports of the word, not just ADD. -/
theorem external_first (pre post : List PairState)
    (a b a' b' : Bool) (op : Cell) (e : Nat)
    (h : RegisterALU.result a b op = (a',b',e)) (ext : e < 8) :
    let n := pre.length+1+post.length
    FirstExit (advance (wordCircuit n)) (fun s => ready s = true)
      ⟨externalEntry pre.length op,
        encodePairs pre ++ RegisterALU.pairReady a b ++ encodePairs post⟩
      ⟨externalExit pre.length e,
        encodePairs pre ++ RegisterALU.pairReady a' b' ++ encodePairs post⟩
      (RegisterALU.visits a b op) := by
  dsimp only
  apply run_first _ (meter_runs (external_meter _ pre post a b a' b' op e h ext)) rfl
  cases a <;> cases b <;> cases op <;> decide

#print axioms external_meter_reverse
#print axioms external_meter
#print axioms external_first
end MarbleCore.RegisterALUWord
