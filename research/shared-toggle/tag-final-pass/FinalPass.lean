namespace TagFinalPass

inductive Letter (α : Type) where
  | data (x : α)
  | pad
  | marker
deriving DecidableEq

inductive Tick (α : Type) where
  | next (word : List (Letter α))
  | halt (word : List (Letter α))
deriving DecidableEq

/-- The restricted terminal-phase tag controller:
    remove two; emit a double of the first terminal, or halt if it is
    the fresh marker. A short queue is invalid, not a successful halt. -/
def tick : List (Letter α) → Option (Tick α)
  | x :: _ :: tail =>
    some (match x with
      | .marker => .halt tail
      | _ => .next (tail ++ [x,x]))
  | _ => none

/-- Exact sequence with halt only on its final step. -/
inductive Halts : Nat → List (Letter α) → List (Letter α) → Prop
  | terminal {w out} : tick w = some (.halt out) → Halts 1 w out
  | progress {n w w' out} :
      tick w = some (.next w') → Halts n w' out → Halts (n+1) w out

/-- The first token of each deleted pair, including a last singleton. -/
def retained : List α → List α
  | [] => []
  | [a] => [a]
  | a :: _ :: tail => a :: retained tail

def twice : List α → List (Letter α)
  | [] => []
  | a :: tail => .data a :: .data a :: twice tail

def markerFrame : List (Letter α) := [.marker,.marker,.pad]

/-- Parity controls the remaining distinguished pad after the marker.
    This independent shape recursion avoids assuming terminal word is
    already paired, or fixing an output length in the decoder. -/
def leftPad : List α → List (Letter α)
  | [] => [.pad]
  | [_] => []
  | _ :: _ :: tail => leftPad tail

def countUntilHalt : List α → Nat
  | [] => 1
  | [_] => 2
  | _ :: _ :: tail => countUntilHalt tail + 1

/-- Strengthened scan with a suffix accumulator. It is to the right
    of the marker and cannot be processed before it. -/
theorem terminalPassAccum (w : List α) (acc : List (Letter α)) :
    Halts (countUntilHalt w) (w.map Letter.data ++ markerFrame ++ acc)
      (leftPad w ++ acc ++ twice (retained w)) := by
  match w with
  | [] =>
    exact .terminal (by simp [tick,markerFrame,leftPad,twice,retained])
  | [a] =>
    exact .progress rfl (.terminal rfl)
  | a :: b :: tail =>
    have more := terminalPassAccum tail (acc ++ [.data a,.data a])
    apply Halts.progress (w' := tail.map Letter.data ++ markerFrame ++ (acc ++ [.data a,.data a]))
    · simp [tick,List.append_assoc]
    · simpa [List.append_assoc,leftPad,retained,twice] using more

theorem terminalPass (w : List α) :
    Halts (countUntilHalt w) (w.map Letter.data ++ markerFrame)
      (leftPad w ++ twice (retained w)) := by
  simpa using terminalPassAccum w []

theorem leftPad_parity (w : List α) :
    leftPad w = if w.length % 2 = 0 then [.pad] else [] := by
  match w with
  | [] => rfl
  | [_] => rfl
  | _ :: _ :: tail =>
    have h : (tail.length + 1 + 1) % 2 = tail.length % 2 := by omega
    simpa [leftPad,h] using leftPad_parity tail

def decodePairs [DecidableEq α] : List (Letter α) → Option (List α)
  | [] => some []
  | .data a :: .data b :: tail =>
    if a = b then (decodePairs tail).map (List.cons a) else none
  | _ => none

def decode [DecidableEq α] : List (Letter α) → Option (List α)
  | .pad :: tail => decodePairs tail
  | w => decodePairs w

@[simp] theorem decodeTwice [DecidableEq α] (w : List α) :
    decodePairs (twice w) = some w := by
  induction w with
  | nil => rfl
  | cons _ _ ih => simp [twice,decodePairs,ih]

theorem decode_terminal_out [DecidableEq α] (w : List α) :
    decode (leftPad w ++ twice (retained w)) = some (retained w) := by
  rw [leftPad_parity]
  by_cases h : w.length % 2 = 0
  · simp [h, decode]
  · simp only [h,if_false,List.nil_append]
    cases retained w <;> simp [twice,decode,decodePairs,decodeTwice]

theorem paired_round_trip (w : List α) :
    retained ((twice w).filterMap (fun x => match x with | .data a => some a | _ => none)) = w := by
  induction w with
  | nil => rfl
  | cons _ _ ih => simp [twice,retained,ih]

/-- Odd output keeps the last observed singleton; it is deleted paired
    with the first marker and then duplicated as usual. -/
example : Halts 3 ([.data 7,.data 9,.data 8] ++ markerFrame)
    [.data 7,.data 7,.data 8,.data 8] := terminalPass [7,9,8]

/-- This pass is not transparent on arbitrary terminal data: its second
    entry (9) is deleted and not returned. Equality depends on the paired
    source representation, not the terminal self-production alone. -/
theorem unpaired_not_preserved :
    Halts 2 ([.data 7,.data 9] ++ markerFrame)
      ([.pad,.data 7,.data 7] : List (Letter Nat)) ∧
      decode [.pad,.data 7,.data 7] ≠ some ([7,9] : List Nat) :=
  ⟨terminalPass [7,9], by decide +kernel⟩

def naiveCollapse [DecidableEq α] : List α → List α
  | [] => []
  | [a] => [a]
  | a :: b :: t => if a = b then naiveCollapse (b :: t) else a :: naiveCollapse (b :: t)

theorem adjacent_dedup_is_not_decode :
    decode ([.data 7,.data 7,.data 7,.data 7] : List (Letter Nat)) = some [7,7] ∧
    naiveCollapse ([7,7,7,7] : List Nat) = [7] := by decide +kernel

example : decode ([.data 7,.data 9] : List (Letter Nat)) = none := by decide +kernel

theorem exact_count (w : List α) : countUntilHalt w = (w.length + 1) / 2 + 1 := by
  match w with
  | [] => change 1 = (0 + 1) / 2 + 1; decide +kernel
  | [_] => change 2 = (1 + 1) / 2 + 1; decide +kernel
  | _ :: _ :: t =>
    have h := exact_count t
    simp only [countUntilHalt, List.length_cons]
    omega

#print axioms terminalPass
#print axioms leftPad_parity
#print axioms decode_terminal_out
#print axioms paired_round_trip
#print axioms exact_count
#print axioms unpaired_not_preserved
#print axioms adjacent_dedup_is_not_decode
end TagFinalPass
