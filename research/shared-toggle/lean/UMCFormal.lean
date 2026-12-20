namespace UMCFormal

inductive Entry where
  | line | switch
  deriving DecidableEq, Repr

inductive Exit where
  | line | zero | one
  deriving DecidableEq, Repr

/-- Fig. 3(e): two entrances share one retained bit. The switch reads before flipping. -/
def primitive : Entry → Bool → Exit × Bool
  | .line, b => (.line, !b)
  | .switch, false => (.zero, true)
  | .switch, true => (.one, false)

inductive Caller where
  | a | b
  deriving DecidableEq, Repr

structure Storage where
  a : Bool
  b : Bool
  deriving DecidableEq, Repr

inductive Position where
  | enter (caller : Caller)
  | afterLine (caller : Caller)
  | done (caller : Caller) (exit : Exit)
  deriving DecidableEq, Repr

structure Configuration where
  position : Position
  storage : Storage
  deriving DecidableEq, Repr

/-- The literal two-component wiring. On entry touch the OTHER component's line;
then touch the caller's switch. Done is a boundary, not a primitive transition. -/
def tick : Configuration → Option Configuration
  | ⟨.enter .a, s⟩ => some ⟨.afterLine .a, { s with b := (primitive .line s.b).2 }⟩
  | ⟨.enter .b, s⟩ => some ⟨.afterLine .b, { s with a := (primitive .line s.a).2 }⟩
  | ⟨.afterLine .a, s⟩ =>
      let (e, a) := primitive .switch s.a
      some ⟨.done .a e, { s with a := a }⟩
  | ⟨.afterLine .b, s⟩ =>
      let (e, b) := primitive .switch s.b
      some ⟨.done .b e, { s with b := b }⟩
  | ⟨.done _ _, _⟩ => none

def beginCall (c : Caller) (s : Storage) : Configuration :=
  ⟨.enter c, s⟩

def coherent (b : Bool) : Storage := ⟨b, b⟩

def oldBitExit : Bool → Exit
  | false => .zero
  | true => .one

def boundary (c : Caller) (read : Bool) : Configuration :=
  ⟨.done c (oldBitExit read), coherent (!read)⟩

/-- Exactly two primitive traversals: the first cannot be mistaken for completion;
the second returns on the called channel and leaves a coherent flipped bit. -/
theorem call_contract (c : Caller) (b : Bool) :
    ∃ mid, tick (beginCall c (coherent b)) = some mid ∧
      mid.position = .afterLine c ∧
      tick mid = some (boundary c b) ∧ tick (boundary c b) = none := by
  cases c <;> cases b <;> exact ⟨_, rfl, rfl, rfl, rfl⟩

/-- Turn a local boundary receipt into the next admissible entry. This represents
external caller scheduling, not a routing or instruction interpreter. -/
def calls : List Caller → Storage → Option (List (Caller × Exit) × Storage)
  | [], s => some ([], s)
  | c :: cs, s => do
    let mid ← tick (beginCall c s)
    let ended ← tick mid
    match ended.position with
    | .done actual e =>
      let (out, after) ← calls cs ended.storage
      pure ((actual, e) :: out, after)
    | _ => none

/-- Independent one-bit specification: report the old bit on the actual caller
channel and flip on every call, irrespective of caller order. -/
def ideal : List Caller → Bool → List (Caller × Exit) × Bool
  | [], b => ([], b)
  | c :: cs, b =>
    let (out, after) := ideal cs (!b)
    ((c, oldBitExit b) :: out, after)

theorem calls_refine_ideal (cs : List Caller) (b : Bool) :
    calls cs (coherent b) = some ((ideal cs b).1, coherent (ideal cs b).2) := by
  induction cs generalizing b with
  | nil => rfl
  | cons c cs ih =>
    obtain ⟨mid, h₁, _, h₂, _⟩ := call_contract c b
    simp [calls, h₁, h₂, boundary, ih, ideal]

example : calls [.a, .a, .b] (coherent false) =
    some ([(.a, .zero), (.a, .one), (.b, .zero)], coherent true) := rfl

/-- Coherence is necessary, not just sufficient: both possible callers reading
the same logical bit at entry forces the two concrete latches to agree. -/
theorem common_read_requires_coherence (s : Storage) (b : Bool)
    (ha : ∃ mid ended, tick (beginCall .a s) = some mid ∧
      tick mid = some ended ∧ ended.position = .done .a (oldBitExit b))
    (hb : ∃ mid ended, tick (beginCall .b s) = some mid ∧
      tick mid = some ended ∧ ended.position = .done .b (oldBitExit b)) :
    s = coherent b := by
  rcases s with ⟨a, d⟩
  cases a <;> cases d <;> cases b <;>
    simp_all [tick, beginCall, primitive, oldBitExit, coherent]

/-- With one entrance wire disabled, the corresponding call cannot finish,
even though the other caller's wiring remains present. -/
def cutEntry (blocked : Caller) (cfg : Configuration) : Option Configuration :=
  match cfg.position with
  | .enter c => if c = blocked then none else tick cfg
  | _ => tick cfg

theorem cut_entry_stops (c : Caller) (s : Storage) :
    cutEntry c (beginCall c s) = none := by
  simp [cutEntry, beginCall]

#print axioms common_read_requires_coherence
#print axioms cut_entry_stops
#print axioms call_contract
#print axioms calls_refine_ideal

end UMCFormal
