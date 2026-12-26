import Flag
import PrimitiveTrace

/-!
# Returning to the calling instruction

Each address has one data switch and a row of m identical flags. A call
sets exactly one flag, crosses the data switch, then enters the first flag
on the lane for the old data bit. A miss preserves the lane and advances
one place. The first hit clears the marker and sends the marble down the
prewired continuation. Every other flag and every other data bit is restored.

The two indices serve different purposes. The instruction index is kept in
the flags, while the bit travels in the choice of inlet.
-/

open FixedNeighbor FixedNeighbor.SignedReplay
namespace Direct

/-- At each address the data site is tagged none and the flags are indexed. -/
abbrev Cell (m : Nat) := Int × Option (Fin m)

abbrev Site (m : Nat) := Pos (Cell m) (Option (Int × Nat))

/-- A fixed destination for each address, instruction and old data bit. -/
abbrev Return (m : Nat) := Int → Fin m → Bool → Site m

variable {m : Nat}

/-- A call starts by setting its own marker. -/
def entry (x : Int) (i : Fin m) : Site m := .inlet (x, some i) setPort

/-- All markers start clear. The unique data switch carries the tape bit. -/
def memory (t : Int → Bool) : Store (Cell m)
  | (x, none) => .leaf (t x)
  | (_, some _) => flag false

/-- Toggle a single tape bit. -/
def flip (t : Int → Bool) (x : Int) : Int → Bool :=
  fun y => if y = x then !(t x) else t y

/-- Failure to find a marker at any index leads to the invalid sink. -/
private def probe (x : Int) (n : Nat) (j : Bool) : Site m :=
  if h : n < m then .inlet (x, some ⟨n, h⟩) (askPort j) else .terminal none

/-- SEND enters the data switch. The next two labels are misses, followed
    by the two hit labels. All destinations are independent of the store. -/
private def links (next : Return m) : Cell m → Nat → Site m
  | (x, some _), 3332 => .inlet (x, none) 0
  | (x, some i), 3333 => probe x (i.val + 1) false
  | (x, some i), 3334 => probe x (i.val + 1) true
  | (x, some i), 3335 => next x i false
  | (x, some i), 3336 => next x i true
  | _, _ => .terminal none

/-- Static primitive wires. The central data switch has just two live outlets. -/
def circuit (next : Return m) : Wire (Cell m) (Option (Int × Nat))
  | (x, none), 0, 0 => probe x 0 false
  | (x, none), 0, 1 => probe x 0 true
  | (x, some i), site, branch => compile flagGraph (links next) (x, some i) site branch
  | _, _, _ => .terminal none

/-- Only the caller's flag differs from an ordinary ready memory. -/
private def armed (x : Int) (i : Fin m) (t : Int → Bool) : Store (Cell m) :=
  replace (memory t) (x, some i) (flag true)

/-- Replacing a flag by the state it already holds leaves the store unchanged. -/
private theorem unchanged (s : Store (Cell m)) (c : Cell m) (b : Bank)
    (same : s c = b) : replace s c b = s := by
  funext p
  by_cases h : p = c
  · subst p
    exact (replace_same s c b).trans same.symm
  · exact replace_other s c p b h

/-- Lift an exact first-exit certificate. The local run gives the final
    state and exit label. The companion onTen trace counts the internal
    visits and excludes the unused padding at every proper position. -/
private theorem lift_exact (next : Return m) (x : Int) (i : Fin m)
    (s : Store (Cell m)) {fuel k port label : Nat} {final : Bank}
    (trace : onTen k port (s (x, some i)) = true)
    (run : execute flagGraph fuel port (s (x, some i)) = some (label, final)) :
    Steps (circuit next) k (resolve (links next) (x, some i) port) s
      (links next (x, some i) label) (replace s (x, some i) final) := by
  induction k generalizing port fuel s with
  | zero =>
    simp only [onTen, decide_eq_true_eq] at trace
    have out : some (port, s (x, some i)) = some (label, final) := by
      cases fuel <;> simpa [execute, trace] using run
    obtain ⟨destination, state⟩ := Prod.mk.inj (Option.some.inj out)
    rw [resolve, if_neg (Nat.not_lt.mpr trace), destination, unchanged _ _ _ state]
    exact .nil _ _
  | succ k ih =>
    obtain ⟨port', b', transition⟩ :
        ∃ q b, advance flagGraph port (s (x, some i)) = (q, b) := ⟨_, _, rfl⟩
    simp only [onTen, transition, Bool.and_eq_true, decide_eq_true_eq] at trace
    obtain ⟨small, tail⟩ := trace
    have inside : port < 3332 := by omega
    have active : ¬port ≥ 3332 := Nat.not_le.mpr inside
    cases fuel with
    | zero => simp [execute, active] at run
    | succ fuel =>
      let s' := replace s (x, some i) b'
      have nextTrace : onTen k port' (s' (x, some i)) = true := by
        simpa [s'] using tail
      have nextRun : execute flagGraph fuel port' (s' (x, some i)) =
          some (label, final) := by simpa [s', execute, active, transition] using run
      have rest := ih s' nextTrace nextRun
      rw [show replace s' (x, some i) final = replace s (x, some i) final from
        replace_twice _ _ _ _] at rest
      have hop := embedded_step (circuit next) flagGraph (links next)
        (x, some i) (fun _ _ => rfl) port s
      rw [transition] at hop
      rw [resolve, if_pos inside]
      exact .more hop rest

/-- The call deposits its instruction index before going to the shared switch. -/
private theorem send (next : Return m) (x : Int) (i : Fin m) (t : Int → Bool) :
    Steps (circuit next) 18 (entry x i) (memory t) (.inlet (x, none) 0) (armed x i t) :=
  lift_exact next x i (memory t) set_trace set_ok

/-- One primitive step reads the old bit, flips it, and begins the scan on
    its dedicated lane. The marker is untouched. -/
private theorem cross_data (next : Return m) (x : Int) (i : Fin m) (t : Int → Bool) :
    step (circuit next) (.inlet (x, none) 0) (armed x i t) =
      some (probe x 0 (t x), armed x i (flip t x)) := by
  have data : armed x i t (x, none) = .leaf (t x) := by simp [armed, memory]
  have dest : circuit next (x, none) (0 / 2) (outlet 0 (.leaf (t x))) =
      probe x 0 (t x) := by cases t x <;> rfl
  have update : replace (armed x i t) (x, none) (.leaf (!(t x))) =
      armed x i (flip t x) := by
    funext c
    obtain ⟨y, tag⟩ := c
    cases tag with
    | none => by_cases h : y = x <;> simp [armed, replace, memory, flip, h]
    | some a => simp [armed, replace, memory]
  rw [step, data, dest, show changed 0 (.leaf (t x)) = .leaf (!(t x)) from rfl, update]

/-- Both query outcomes restore the flag to its canonical clear state. -/
private theorem query (next : Return m) (x : Int) (a : Fin m) (j b : Bool)
    (s : Store (Cell m)) (ready : s (x, some a) = flag b) :
    Steps (circuit next) (if b then 6 else 10) (probe x a.val j) s
        (if b then next x a j else probe x (a.val + 1) j)
        (replace s (x, some a) (flag false)) := by
  have run := ask_ok j b
  have trace := ask_trace j b
  rw [← ready] at run trace
  have path := lift_exact next x a s trace run
  have port : (probe x a.val j : Site m) = .inlet (x, some a) (askPort j) :=
    dif_pos a.isLt
  have dest : links next (x, some a) ((if b then 3335 else 3333) + j.toNat) =
      (if b then next x a j else probe x (a.val + 1) j) := by
    cases b <;> cases j <;> rfl
  rw [dest, resolve, if_pos (askPort_lt j), ← port] at path
  exact path

/-- The query at the caller's marker clears it and takes the return wire. -/
private theorem hit (next : Return m) (x : Int) (i : Fin m) (j : Bool)
    (t : Int → Bool) :
    Steps (circuit next) 6 (probe x i.val j) (armed x i t)
        (next x i j) (memory t) := by
  have path := query next x i j true (armed x i t) (replace_same _ _ _)
  have clear : replace (armed x i t) (x, some i) (flag false) = memory t :=
    (replace_twice (memory t) (x, some i) (flag true) (flag false)).trans
      (unchanged (memory t) (x, some i) (flag false) rfl)
  rw [clear] at path
  exact path

/-- A query before the marker is a miss, leaving the entire store unchanged. -/
private theorem miss (next : Return m) (x : Int) (i a : Fin m) (j : Bool)
    (t : Int → Bool) (before : a.val < i.val) :
    Steps (circuit next) 10 (probe x a.val j) (armed x i t)
        (probe x (a.val + 1) j) (armed x i t) := by
  have ne : a ≠ i := fun h => Nat.ne_of_lt before (congrArg Fin.val h)
  have same : armed x i t (x, some a) = flag false := by simp [armed, ne, memory]
  have path := query next x a j false (armed x i t) same
  rw [unchanged _ _ _ same] at path
  exact path

/-- With d markers still to pass, there are d misses and one hit. -/
private theorem scan (next : Return m) (x : Int) (i : Fin m) (j : Bool)
    (t : Int → Bool) (n d : Nat) (distance : n + d = i.val) :
    Steps (circuit next) (10 * d + 6) (probe x n j) (armed x i t)
        (next x i j) (memory t) := by
  induction d generalizing n with
  | zero =>
    have eq : n = i.val := by omega
    subst n
    exact hit next x i j t
  | succ d ih =>
    have before : n < i.val := by omega
    let a : Fin m := ⟨n, Nat.lt_trans before i.isLt⟩
    have first := miss next x i a j t before
    have rest := ih (n + 1) (by omega)
    rw [show 10 * (d + 1) + 6 = 10 + (10 * d + 6) by omega]
    exact first.append rest

/-- Setting the marker takes 18 visits. Crossing the data switch takes one.
    Each earlier marker costs ten visits and the final hit costs six.
    The cost is independent of both the data bit and the continuation. -/
theorem call_exact (next : Return m) (x : Int) (i : Fin m) (t : Int → Bool) :
    Steps (circuit next) (25 + 10 * i.val) (entry x i) (memory t)
      (next x i (t x)) (memory (flip t x)) := by
  have finish := scan next x i (t x) (flip t x) 0 i.val (Nat.zero_add _)
  have after := Steps.more (cross_data next x i t) finish
  rw [show 25 + 10 * i.val = 18 + (10 * i.val + 6 + 1) by omega]
  exact (send next x i t).append after

/-- Every call returns on the wire for its own index and the old data bit.
    One flag set, one data crossing and at most m queries suffice. All
    auxiliary switches are ready again at the return port. -/
theorem call_bound (next : Return m) (x : Int) (i : Fin m) (t : Int → Bool) :
    ∃ k, 0 < k ∧ k ≤ 101 + 100 * m ∧
      Steps (circuit next) k (entry x i) (memory t)
        (next x i (t x)) (memory (flip t x)) := by
  exact ⟨25 + 10 * i.val, by omega, by omega, call_exact next x i t⟩

/-- The exact return contract without an explicit time budget. -/
theorem call (next : Return m) (x : Int) (i : Fin m) (t : Int → Bool) :
    ∃ k, 0 < k ∧ Steps (circuit next) k (entry x i) (memory t)
      (next x i (t x)) (memory (flip t x)) := by
  obtain ⟨k, pos, _, path⟩ := call_bound next x i t
  exact ⟨k, pos, path⟩

#print axioms call_exact
#print axioms call_bound
#print axioms call
end Direct
