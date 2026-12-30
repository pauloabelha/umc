import Binary
import Drain

/-!
# Reading a terminal configuration

A header specifies the source state and scanned bit. The lengths of the
unary runs on either side of the separator recover the two tape halves.
The parser both recovers every payload and rejects malformed words.
-/
namespace Cocke
variable {n : Nat}

private def counters : List (Letter n) → Option (Nat × Nat)
  | .L :: xs => (counters xs).map fun v => (v.1+1, v.2)
  | .M :: xs =>
    if xs = List.replicate xs.length .R then some (0, xs.length) else none
  | _ => none

private theorem counters_ok (l r : Nat) :
    counters (n := n) (List.replicate l .L ++ .M :: List.replicate r .R) =
      some (l, r) := by
  induction l with
  | zero => simp [counters]
  | succ l ih =>
    rw [List.replicate_succ, List.cons_append, counters, ih]
    rfl

private theorem counters_sound {xs : List (Letter n)} {v : Nat × Nat}
    (h : counters xs = some v) :
    xs = List.replicate v.1 .L ++ .M :: List.replicate v.2 .R := by
  induction xs generalizing v with
  | nil => cases h
  | cons a xs ih =>
    cases a with
    | L =>
      rw [counters] at h
      obtain ⟨p, hp, rfl⟩ := Option.map_eq_some_iff.mp h
      exact congrArg (.L :: ·) (ih hp)
    | M =>
      rw [counters] at h
      split at h
      · rename_i e
        cases h
        exact congrArg (.M :: ·) e
      · cases h
    | _ => cases h

/-- Read state and scanned symbol, count Ls, require M, then accept only Rs. -/
def decode : List (Letter n) → Option (Config n)
  | .state q b :: xs => (counters xs).map fun v =>
      {state := q, read := b, left := v.1, right := v.2}
  | _ => none

@[simp] theorem decode_payload (c : Config n) : decode (payload c) = some c := by
  rw [payload, decode, counters_ok]
  rfl

theorem decode_iff {w : List (Letter n)} {c : Config n} :
    decode w = some c ↔ w = payload c := by
  refine ⟨fun h => ?_, fun h => h.symm ▸ decode_payload c⟩
  cases w with
  | nil => cases h
  | cons a xs =>
    cases a with
    | state q b =>
      rw [decode] at h
      obtain ⟨v, ok, rfl⟩ := Option.map_eq_some_iff.mp h
      rw [counters_sound ok]
      rfl
    | _ => cases h

theorem payload_inj {c d : Config n} (h : payload c = payload d) : c = d := by
  apply Option.some.inj
  rw [← decode_payload, ← decode_payload d, h]

theorem payload_nonempty (c : Config n) : payload c ≠ [] := by
  simp [payload]

/-- Every output letter survives a single additional copy pass of the tag machine. -/
theorem payload_stable (M : Machine n) (c : Config n) (x : Letter n)
    (hx : x ∈ payload c) :
    x ≠ (compiler M).stop ∧ (compiler M).rule x = [x,x] := by
  simp only [payload, List.mem_cons, List.mem_append, List.mem_replicate] at hx
  rcases hx with rfl | ⟨_, rfl⟩ | rfl | ⟨_, rfl⟩ <;> simp [compiler, production]

/-- At a source halt, process the two unary counters in order. The stop
    pair reaches the front as soon as both counts have been copied. -/
theorem macro_halt {M : Machine n} {c : Config n} (h : M c.state c.read = none) :
    Runs (compiler M) (word c) (haltWord c) := by
  have stop (k : Kind) : (compiler M).rule (.tag c.key k) = finish c.key k := by
    simp [compiler, production, Config.key, h]
  let first : List (Letter n) :=
    [.Z, .Z, .state c.state c.read, .state c.state c.read] ++ pairs .L .L c.left
  have left : Runs (compiler M) (word c)
      (block (.tag c.key .B) (.tag c.key .b) c.right ++ first) := by
    simpa [word, block, stop, finish, first, List.append_assoc] using
      drain_head (tag_live M c.key .A) (tag_live M c.key .a) .pad .pad c.left
        (block (.tag c.key .B) (.tag c.key .b) c.right)
  apply left.trans
  have terminal : haltWord c = first ++ [.M,.M] ++ pairs .R .R c.right := by
    have rep := @paired_replicate (Letter n)
    unfold paired at rep
    simp [haltWord, first, payload, paired, rep, List.append_assoc]
  rw [terminal]
  simpa [block, stop, finish] using
    drain_head (tag_live M c.key .B) (tag_live M c.key .b) .pad .pad c.right first

#print axioms macro_halt
#print axioms decode_payload
#print axioms decode_iff
#print axioms payload_stable
end Cocke
