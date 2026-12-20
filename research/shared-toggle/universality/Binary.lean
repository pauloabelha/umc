import Tag

/-!
# A binary Turing machine and its deletion-two alphabet

The low bit of each natural is the nearest tape square on that side.
Zero digits beyond the most significant one represent the blank background.
A control key records both the ordinary state and the symbol under the head.
-/
namespace Cocke

structure Action (n : Nat) where
  write : Bool
  left : Bool
  next : Fin n
deriving DecidableEq

abbrev Machine (n : Nat) := Fin n → Bool → Option (Action n)

/-- Both constructions in §15 run this same two-state transition table.
    Starting over a blank tape, leave 1 at the origin and the chosen bit to its right. -/
def Examples.writer (bit : Bool) : Machine 2 := fun q read =>
  if q = 0 then some ⟨true, false, 1⟩
  else if read then none else some ⟨bit, true, 1⟩

structure Config (n : Nat) where
  state : Fin n
  read : Bool
  left : Nat
  right : Nat
deriving DecidableEq

variable {n : Nat}

/-- Write in the scanned square. Push that bit onto the side being left,
    and pop the opposite side to find the new scanned bit. -/
def move (c : Config n) (a : Action n) : Config n :=
  if a.left then
    ⟨a.next, c.left % 2 == 1, c.left / 2, 2*c.right + a.write.toNat⟩
  else
    ⟨a.next, c.right % 2 == 1, 2*c.left + a.write.toNat, c.right / 2⟩

inductive Trace (M : Machine n) : Nat → Config n → Config n → Prop where
  | nil (c) : Trace M 0 c c
  | more {c f : Config n} {a : Action n} {k : Nat}
      (h : M c.state c.read = some a) (rest : Trace M k (move c a) f) :
      Trace M (k+1) c f

structure Key (n : Nat) where
  q : Fin n
  bit : Bool
deriving DecidableEq

def Config.key (c : Config n) : Key n := ⟨c.state, c.read⟩

/-- X and Y implement the two rotations needed for a leftward move. -/
inductive Kind where
  | A | a | B | b | X | x | Y | y | C | c | S | s
  | D (bit : Bool) | d (bit : Bool) | T (bit : Bool) | t (bit : Bool)
deriving DecidableEq

inductive Letter (n : Nat) where
  | tag (i : Key n) (k : Kind)
  | state (q : Fin n) (bit : Bool)
  | Z | pad | L | M | R
deriving DecidableEq

def kinds : List Kind :=
  [.A,.a,.B,.b,.X,.x,.Y,.y,.C,.c,.S,.s,.D true,.D false,.d true,.d false,
   .T true,.T false,.t true,.t false]

theorem mem_kinds (k : Kind) : k ∈ kinds := by
  cases k <;> first | decide | (rename_i bit; cases bit <;> decide)

def keys (n : Nat) : List (Key n) :=
  (List.finRange n).flatMap fun q => [⟨q,false⟩,⟨q,true⟩]

theorem mem_keys (i : Key n) : i ∈ keys n := by
  obtain ⟨q,b⟩ := i
  have h : q ∈ List.finRange n := List.mem_iff_getElem.mpr ⟨q.val,by simp,by simp⟩
  refine List.mem_flatMap.mpr ⟨q, h, ?_⟩
  cases b <;> simp

/-- The terminal alphabet comes first. The numeric code of every
    output letter is consequently independent of the program. -/
def alphabet (n : Nat) : List (Letter n) :=
  [.Z,.pad,.L,.M,.R] ++ ((keys n).map fun i => .state i.q i.bit) ++
    ((keys n).flatMap fun i => kinds.map (.tag i))

theorem mem_alphabet (x : Letter n) : x ∈ alphabet n := by
  cases x with
  | tag i k =>
    exact List.mem_append_right _ (List.mem_flatMap.mpr ⟨i, mem_keys i,
      List.mem_map.mpr ⟨k,mem_kinds k,rfl⟩⟩)
  | state q b =>
    exact List.mem_append_left _ (List.mem_append_right _
      (List.mem_map.mpr ⟨⟨q,b⟩,mem_keys _,rfl⟩))
  | _ => simp [alphabet]

def block (top unit : Letter n) (len : Nat) : List (Letter n) :=
  top :: .pad :: pairs unit .pad len

def word (c : Config n) : List (Letter n) :=
  block (.tag c.key .A) (.tag c.key .a) c.left ++
  block (.tag c.key .B) (.tag c.key .b) c.right

def payload (c : Config n) : List (Letter n) :=
  .state c.state c.read :: (List.replicate c.left .L ++ .M :: List.replicate c.right .R)

def haltWord (c : Config n) : List (Letter n) := .Z :: .Z :: paired (payload c)

/-- A one in the write slot contributes an extra copy of the count pair. -/
def pushHead (i : Key n) (write : Bool) : List (Letter n) :=
  .tag i .C :: .pad :: (if write then [.tag i .c,.pad] else [])

def pushUnit (i : Key n) : List (Letter n) :=
  [.tag i .c,.pad,.tag i .c,.pad]

def Action.out (a : Action n) (bit : Bool) (r l : Kind) : Letter n :=
  .tag ⟨a.next,bit⟩ (if a.left then l else r)

def firstOut (a : Action n) (bit : Bool) := a.out bit .A .Y
def firstUnit (a : Action n) (bit : Bool) := a.out bit .a .y
def secondOut (a : Action n) (bit : Bool) := a.out bit .B .A
def secondUnit (a : Action n) (bit : Bool) := a.out bit .b .a

/-- A step of the source machine is implemented by a succession of passes.
    The even case inserts one leading pad to repair the deletion alignment. -/
def normal (i : Key n) (act : Action n) : Kind → List (Letter n)
  | .A => if act.left then [.tag i .X,.pad] else pushHead i act.write
  | .a => if act.left then [.tag i .x,.pad] else pushUnit i
  | .B => if act.left then pushHead i act.write else [.tag i .S]
  | .b => if act.left then pushUnit i else [.tag i .s]
  | .X => [.tag i .S]
  | .x => [.tag i .s]
  | .C => [.tag i (.D true),.tag i (.D false)]
  | .c => [.tag i (.d true),.tag i (.d false)]
  | .S => [.tag i (.T true),.tag i (.T false)]
  | .s => [.tag i (.t true),.tag i (.t false)]
  | .D true => [firstOut act true,.pad]
  | .D false => [.pad,firstOut act false,.pad]
  | .d b => [firstUnit act b,.pad]
  | .T b => [secondOut act b,.pad]
  | .t b => [secondUnit act b,.pad]
  | .Y => [.tag i .B,.pad]
  | .y => [.tag i .b,.pad]

/-- The state and scanned bit precede two unary counts separated by M. -/
def finish (i : Key n) : Kind → List (Letter n)
  | .A => [.Z,.Z,.state i.q i.bit,.state i.q i.bit]
  | .a => [.L,.L]
  | .B => [.M,.M]
  | .b => [.R,.R]
  | .Y => [.tag i .B,.pad]
  | .y => [.tag i .b,.pad]
  | k => [.tag i k,.tag i k]

def production (M : Machine n) : Letter n → List (Letter n)
  | .tag i k => match M i.q i.bit with
    | some a => normal i a k
    | none => finish i k
  | .Z => [.Z,.Z,.Z]
  | x => [x,x]

theorem normal_nonempty (i : Key n) (a : Action n) (k : Kind) : normal i a k ≠ [] := by
  cases k <;> try (rename_i bit; cases bit)
  all_goals cases h : a.left <;> simp [normal,pushHead,pushUnit,h]

theorem production_nonempty (M : Machine n) (x : Letter n) : production M x ≠ [] := by
  cases x with
  | tag i k =>
    simp only [production]
    split
    · exact normal_nonempty _ _ _
    · cases k <;> simp [finish]
  | _ => simp [production]

def compiler (M : Machine n) : Tag (Letter n) where
  letters := alphabet n
  complete := mem_alphabet
  rule := production M
  nonempty := production_nonempty M
  stop := .Z

theorem tag_live (M : Machine n) (i : Key n) (k : Kind) :
    Letter.tag i k ≠ (compiler M).stop := by simp [compiler]

theorem normal_rule {M : Machine n} {i : Key n} {a : Action n}
    (h : M i.q i.bit = some a) (k : Kind) :
    (compiler M).rule (.tag i k) = normal i a k := by simp [compiler,production,h]

end Cocke
