inductive Tree (α : Type) where
  | leaf (x : α)
  | node (l r : Tree α)
deriving DecidableEq
instance [Inhabited α] : Inhabited (Tree α) := ⟨.leaf default⟩

def Tree.bitEq : Tree Bool → Tree Bool → Bool
  | .leaf a, .leaf b => a == b
  | .node a b, .node c d => a.bitEq c && b.bitEq d
  | _, _ => false

def Tree.read (p i : Nat) : Tree α → α
  | .leaf x => x
  | .node l r => if i < p then l.read (p / 2) i else r.read (p / 2) (i - p)

def Tree.put (p i : Nat) (x : α) : Tree α → Tree α
  | .leaf _ => .leaf x
  | .node l r => if i < p then .node (l.put (p / 2) i x) r else .node l (r.put (p / 2) (i - p) x)

def advance (w : Tree (Nat × Nat × Nat)) (pos : Nat) (s : Tree Bool) : Nat × Tree Bool :=
  let i := pos / 2
  let old := s.read 1024 i
  let (a,b,c) := w.read 1024 i
  let next := if pos % 2 == 1 then c else if old then b else a
  (next,s.put 1024 i (!old))

def execute (w : Tree (Nat × Nat × Nat)) (limit pos : Nat) (s : Tree Bool) : Option (Nat × Tree Bool) :=
  if pos ≥ 3332 then some (pos,s) else
    match limit with
    | 0 => none
    | k+1 =>
      let (next,s') := advance w pos s
      execute w k next s'
