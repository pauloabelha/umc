import Unbounded
import Tag

/-!
A movable cut on a finite tape. The control specifies which of the two
neighbouring symbols is under the head. The turning position after q4
uses the same table state as q7 with a different cut convention.
-/
open FixedNeighbor.SignedReplay
namespace Seven
abbrev W := List Sym
inductive Mode where
  | s1 | s2 | s3 | s4 | s5 | s6 | s7 | turn
  deriving DecidableEq
open Mode

/-- All paths are nonempty. The numeric letters in order are blank, y, 1, A.
For s1, s3, s4 and turn the head scans the last symbol of the left list.
For s2, s5, s6 and s7 it scans the first symbol of the right list. -/
inductive Path : W → Mode → W → W → Mode → W → Prop where
  | s1_0 (l r : W) : Path (l ++ [0]) s1 r l s1 (0 :: r)
  | s1_1 (l r : W) : Path (l ++ [1]) s1 r l s1 (0 :: r)
  | s1_3 (l r : W) : Path (l ++ [3]) s1 r l s1 (2 :: r)
  | s1_2 (l r : W) (x : Sym) : Path (l ++ [x, 2]) s1 r l s2 (x :: 2 :: r)
  | s2_0 (l r : W) : Path l s2 (0 :: r) (l ++ [1]) s2 r
  | s2_2 (l r : W) : Path l s2 (2 :: r) (l ++ [3]) s2 r
  | s2_1 (l r : W) : Path l s2 (1 :: r) l s1 (0 :: r)
  | s2_3 (l r : W) : Path l s2 (3 :: r) (l ++ [1]) s6 r
  | s3_1 (l r : W) : Path (l ++ [1]) s3 r l s3 (1 :: r)
  | s3_2 (l r : W) : Path (l ++ [2]) s3 r l s3 (3 :: r)
  | s3_3 (l r : W) : Path (l ++ [3]) s3 r l s4 (2 :: r)
  | s4_1 (l r : W) : Path (l ++ [1]) s4 r l s4 (1 :: r)
  | s4_3 (l r : W) : Path (l ++ [3]) s4 r l s4 (2 :: r)
  | s4_0 (l r : W) : Path (l ++ [0]) s4 r (l ++ [1]) s5 r
  | s4_2 (l r : W) : Path (l ++ [2]) s4 r l turn (2 :: r)
  | s5_1 (l r : W) : Path l s5 (1 :: r) (l ++ [1]) s5 r
  | s5_2 (l r : W) : Path l s5 (2 :: r) (l ++ [3]) s5 r
  | s5_3 (l r : W) : Path l s5 (3 :: r) (l ++ [2]) s5 r
  | s5_0 (l : W) : Path l s5 [] l s3 [1]
  | s6_1 (l r : W) : Path l s6 (1 :: r) (l ++ [1]) s6 r
  | s6_2 (l r : W) : Path l s6 (2 :: r) (l ++ [3]) s6 r
  | s6_3 (l r : W) : Path l s6 (3 :: r) (l ++ [2]) s6 r
  | s6_0 (l : W) : Path l s6 [] l s3 [3]
  | turn_0 (l r : W) : Path (l ++ [0]) turn r (l ++ [1]) s6 r
  | turn_2 (l r : W) : Path (l ++ [2]) turn r (l ++ [2]) s7 r
  | s7_1 (l r : W) : Path l s7 (1 :: r) (l ++ [0]) s7 r
  | s7_2 (l r : W) : Path l s7 (2 :: r) (l ++ [2]) s7 r
  | s7_3 (l r : W) : Path l s7 (3 :: r) (l ++ [0]) s2 r
  | trans {l m n : W} {q q' q'' : Mode} {r s t : W} :
      Path l q r m q' s → Path m q' s n q'' t → Path l q r n q'' t

def paint (x : Sym) : Sym := if x = 2 then 3 else 1
def digit (x : Sym) : Sym := if x = 3 then 2 else 0
abbrev Binary (w : W) := ∀ x ∈ w, x = 0 ∨ x = 2
abbrev Data (w : W) := ∀ x ∈ w, x = 1 ∨ x = 3
abbrev zs (n : Nat) : W := List.replicate n 0
abbrev ys (n : Nat) : W := List.replicate n 1

/-- A skip moves to the preceding '1', taking one extra symbol with it. -/
inductive Skip : Nat → W → Prop where
  | nil : Skip 0 []
  | more {n w} (x : Sym) (hx : x = 0 ∨ x = 2) (k : Nat) (tail : Skip n w) :
      Skip (n+1) (zs k ++ [x,2] ++ w)

def frag : W → W
  | [] => []
  | a :: xs => frag xs ++ (if a = 3 then [0,2] else [0])
end Seven
