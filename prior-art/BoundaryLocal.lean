import BoundaryAlternator

/-!
A fixed two-armed nearest-neighbour circuit. The only unbounded index is a
site address in the static wiring. A controller and two half-lines of identical
tiles communicate by finite messages. Each tile keeps one live symbol and one
read-only initial symbol. None denotes the end of the allocated prefix.
There are no calls to an oracle or to a global erase operation.
-/
namespace PriorArt.BoundaryLocal
open Network Common

inductive Site where
  | hub
  | arm (side : Bool) (depth : Nat)
deriving DecidableEq

/-- False is the left arm, true the right arm. -/
inductive Request where
  | push (b : Bool)
  | pop
  | reset
deriving DecidableEq

inductive Reply where
  | pushed
  | popped (b : Option Bool)
  | restored
deriving DecidableEq

inductive Port where
  | gate (i : Bool)
  | outward (op : Request)
  | inward (result : Reply)
  | landed (side : Bool) (result : Reply)
deriving DecidableEq

inductive Wire where
  | launch (side : Bool) (op : Request)
  | farther (op : Request)
  | nearer (result : Reply)
  | again (i : Bool)
  | exit
deriving DecidableEq

structure Head (n : Nat) where
  q : Fin n
  read : Bool
  phase : Bool
deriving DecidableEq

inductive Memory (n : Nat) where
  | control (h : Head n)
  | tile (live seed : Option Bool)
deriving DecidableEq

abbrev Pos := Position Site Port Unit
abbrev Store (n : Nat) := Site → Memory n
abbrev State (n : Nat) := Config Site Port Unit (Memory n)

variable {n : Nat}

def gate (i : Bool) : Pos := .inlet .hub (.gate i)
def out (d : Bool) (k : Nat) (op : Request) : Pos := .inlet (.arm d k) (.outward op)
def inward (d : Bool) (k : Nat) (m : Reply) : Pos := .inlet (.arm d k) (.inward m)
def landed (d : Bool) (m : Reply) : Pos := .inlet .hub (.landed d m)
def back (d : Bool) : Nat → Reply → Pos
  | 0, m => landed d m
  | k+1, m => inward d k m

/-- No address appears in a message. The receiving site is determined by
the source site and a fixed, local output wire. Mismatched ports are unused. -/
def wire : Site → Wire → Pos
  | .hub,.again i => gate i
  | .hub,.launch d op => out d 0 op
  | .arm d k,.farther op => out d (k+1) op
  | .arm d k,.nearer m => back d k m
  | _,_ => .exit ()

def tileVisit (live seed : Option Bool) : Port → Option (Wire × Memory n)
  | .outward (.push b) =>
    some (match live with
          | none => .nearer .pushed
          | some v => .farther (.push v), .tile (some b) seed)
  | .outward .pop =>
    some (if live.isSome then .farther .pop else .nearer (.popped none),.tile live seed)
  | .outward .reset =>
    some (if live.isSome || seed.isSome then .farther .reset else .nearer .restored,
          .tile seed seed)
  | .inward (.popped carry) => some (.nearer (.popped live),.tile carry seed)
  | .inward m => some (.nearer m,.tile live seed)
  | _ => none

/-- At a successful instruction, the new control and phase can be
committed before the push and pop. Its next read value is supplied on return. -/
def hubVisit (M : Cocke.Machine n) (start : Head n) (h : Head n) :
    Port → Option (Wire × Memory n)
  | .gate i =>
    if i = h.phase then
      match M h.q h.read with
      | none => some (.again (!i),.control h)
      | some a => some (.launch a.left (.push a.write),.control ⟨a.next,false,!i⟩)
    else some (.launch false .reset,.control h)
  | .landed d .pushed => some (.launch (!d) .pop,.control h)
  | .landed _ (.popped b) =>
    some (.again (!h.phase),.control { h with read := b.getD false })
  | .landed false .restored => some (.launch true .reset,.control h)
  | .landed true .restored => some (.exit,.control start)
  | _ => none

def circuit (M : Cocke.Machine n) (start : Head n) : Circuit Site Port Wire Unit (Memory n) where
  component s := ⟨fun p b =>
    match s,b with
    | .hub,.control h => hubVisit M start h p
    | .arm _ _,.tile live seed => tileVisit live seed p
    | _,_ => none⟩
  wire := wire

def Private : Pos → Prop
  | .exit _ | .inlet .hub (.gate _) => False
  | _ => True

theorem back_private (d : Bool) (k : Nat) (m : Reply) : Private (back d k m) := by
  cases k <;> trivial

abbrev Plant (n : Nat) := Circuit Site Port Wire Unit (Memory n)

/-- All interior positions must be private. The path ends at the next
boundary if the last position is public. -/
inductive Path (c : Plant n) : Pos → Store n → Pos → Store n → Nat → Prop where
  | one {p s q t} (h : advance c ⟨p,s⟩ = some ⟨q,t⟩) : Path c p s q t 1
  | join {p s q t r u k l}
      (pre : Path c p s q t k) (mid : Private q) (post : Path c q t r u l) :
      Path c p s r u (k+l)

theorem Path.run_to {c : Plant n} {p q s t k} (h : Path c p s q t k) :
    0 < k ∧ run (advance c) k ⟨p,s⟩ = some ⟨q,t⟩ := by
  induction h with
  | one a => exact ⟨by decide,by rw [run,a];rfl⟩
  | join _ _ _ a b => exact ⟨by omega,transaction_compose c _ _ _ _ _ a.2 b.2⟩

theorem Path.interior {c : Plant n} {p q s t k} (h : Path c p s q t k)
    (i : Nat) (hi : 0 < i) (small : i < k) :
    ∃ u : State n, run (advance c) i ⟨p,s⟩ = some u ∧ Private u.position := by
  induction h generalizing i with
  | one _ => omega
  | @join p s q t r u k l pre mid _ ih jh =>
    rcases Nat.lt_trichotomy i k with h|h|h
    · exact ih i hi h
    · subst i; exact ⟨⟨q,t⟩,pre.run_to.2,mid⟩
    · obtain ⟨w,a,b⟩ := jh (i-k) (by omega) (by omega)
      exact ⟨w,by rw [show i = k + (i-k) by omega, run_append, pre.run_to.2]; exact a,b⟩

/-- Lay out a contiguous suffix of the physical arm starting at k.
Everything else, including all of the other arm, belongs to the frame s. -/
def arm (d : Bool) (k : Nat) (xs ys : List Bool) (s : Store n) : Store n
  | .hub => s .hub
  | .arm e j =>
    if e = d ∧ k ≤ j then .tile xs[j-k]? ys[j-k]? else s (.arm e j)

theorem arm_here (d : Bool) (k : Nat) (xs ys : List Bool) (s : Store n) :
    arm d k xs ys s (.arm d k) = .tile xs.head? ys.head? := by
  simp [arm,List.head?_eq_getElem?]

theorem unroll (d : Bool) (k : Nat) (xs ys : List Bool) (s : Store n)
    (x : Option Bool) :
    update (arm d k xs ys s) (.arm d k) (.tile x ys.head?) =
      arm d (k+1) xs.tail ys.tail (update s (.arm d k) (.tile x ys.head?)) := by
  funext z
  cases z with
  | hub => rfl
  | arm e j =>
    by_cases h : e = d
    · subst e
      rcases Nat.lt_trichotomy j k with lt|eq|gt
      · simp [update,arm,Nat.ne_of_lt lt,Nat.not_le_of_gt lt,
          show ¬ k+1 ≤ j by omega]
      · subst j; simp [update,arm,show ¬ k+1 ≤ k by omega]
      · simp [update,arm,show j ≠ k by omega, Nat.le_of_lt gt,
          show k+1 ≤ j by omega,List.getElem?_tail,show j-(k+1)+1=j-k by omega]
    · simp [update,arm,h]

theorem update_self (s : Store n) (z : Site) :
    update s z (s z) = s := by
  funext a; by_cases e : a=z <;> simp [update,e]

theorem arm_eq (d : Bool) (k : Nat) (xs ys : List Bool) (s : Store n) :
    arm d k xs ys s =
      arm d (k+1) xs.tail ys.tail (update s (.arm d k) (.tile xs.head? ys.head?)) := by
  rw [← unroll, ← arm_here d k xs ys s, update_self]

theorem head_swap (d : Bool) (k : Nat) (xs ys : List Bool) (s : Store n)
    (x y : Option Bool) :
    update (arm d (k+1) xs.tail ys.tail (update s (.arm d k) (.tile x ys.head?)))
      (.arm d k) (.tile y ys.head?) =
      arm d (k+1) xs.tail ys.tail (update s (.arm d k) (.tile y ys.head?)) := by
  rw [← unroll,← unroll]
  funext z; by_cases e : z=.arm d k <;> simp [update,e]

variable (M : Cocke.Machine n) (start : Head n)

theorem step_tile (d : Bool) (k : Nat) (s : Store n) (p : Port) {x y w z}
    (here : s (.arm d k) = .tile x y)
    (step : tileVisit (n := n) x y p = some (w,z)) :
    Path (circuit M start) (.inlet (.arm d k) p) s (wire (.arm d k) w)
      (update s (.arm d k) z) 1 :=
  .one (cross_wire _ _ _ _ _ _ (by simp [circuit,here,step]))

theorem step_tile_keep (d : Bool) (k : Nat) (s : Store n) (p : Port) {x y w}
    (here : s (.arm d k) = .tile x y)
    (step : tileVisit (n := n) x y p = some (w,.tile x y)) :
    Path (circuit M start) (.inlet (.arm d k) p) s (wire (.arm d k) w) s 1 := by
  have a := step_tile M start d k s p here step
  rw [← here,update_self] at a
  exact a

theorem push (d : Bool) (k : Nat) (s : Store n) (xs ys : List Bool) (b : Bool) :
    Path (circuit M start) (out d k (.push b)) (arm d k xs ys s)
      (back d k .pushed) (arm d k (b::xs) ys s) (2*xs.length+1) := by
  induction xs generalizing k s ys b with
  | nil =>
    have a := step_tile M start d k _ (.outward (.push b)) (arm_here d k [] ys s)
      (w := .nearer .pushed) (z := .tile (some b) ys.head?) rfl
    rw [unroll] at a
    rw [arm_eq d k (b::[]) ys s]
    exact a
  | cons x xs ih =>
    have a := step_tile M start d k _ (.outward (.push b)) (arm_here d k (x::xs) ys s)
      (w := .farther (.push x)) (z := .tile (some b) ys.head?) rfl
    rw [unroll] at a
    have c := ih (k+1) (update s (.arm d k) (.tile (some b) ys.head?)) ys.tail x
    rw [arm_eq d k (b::x::xs) ys s]
    have f := step_tile_keep M start d k
      (arm d (k+1) (x::xs) ys.tail (update s (.arm d k) (.tile (some b) ys.head?)))
      (.inward .pushed) (x := some b) (y := ys.head?) (w := .nearer .pushed)
      (by simp [arm,show ¬k+1 ≤ k by omega]) rfl
    rw [show 2*(x::xs).length+1 = 1+(2*xs.length+1)+1 by simp;omega]
    exact (a.join (by trivial) c).join (by trivial) f

theorem pop (d : Bool) (k : Nat) (s : Store n) (xs ys : List Bool) :
    Path (circuit M start) (out d k .pop) (arm d k xs ys s)
      (back d k (.popped xs.head?)) (arm d k xs.tail ys s) (2*xs.length+1) := by
  induction xs generalizing k s ys with
  | nil =>
    exact step_tile_keep M start d k _ (.outward .pop) (arm_here d k [] ys s)
      (w := .nearer (.popped none)) rfl
  | cons x xs ih =>
    have a := step_tile M start d k _ (.outward .pop) (arm_here d k (x::xs) ys s)
      (w := .farther .pop) (z := .tile (some x) ys.head?) rfl
    rw [unroll] at a
    have c := ih (k+1) (update s (.arm d k) (.tile (some x) ys.head?)) ys.tail
    have f := step_tile M start d k
      (arm d (k+1) xs.tail ys.tail (update s (.arm d k) (.tile (some x) ys.head?)))
      (.inward (.popped xs.head?)) (x := some x) (y := ys.head?) (w := .nearer (.popped (some x)))
      (z := .tile xs.head? ys.head?) (by simp [arm,show ¬k+1 ≤ k by omega]) rfl
    rw [head_swap d k xs ys s, ← arm_eq] at f
    rw [show 2*(x::xs).length+1 = 1+(2*xs.length+1)+1 by simp;omega]
    exact (a.join (by trivial) c).join (by trivial) f

theorem restore (d : Bool) (k : Nat) (s : Store n) (xs ys : List Bool) :
    Path (circuit M start) (out d k .reset) (arm d k xs ys s)
      (back d k .restored) (arm d k ys ys s) (2*max xs.length ys.length+1) := by
  by_cases ht : xs = [] ∧ ys = []
  · rcases ht with ⟨rfl,rfl⟩
    exact step_tile_keep M start d k _ (.outward .reset) (arm_here d k [] [] s)
      (w := .nearer .restored) rfl
  have less : max xs.tail.length ys.tail.length < max xs.length ys.length := by
    simp only [List.length_tail]; simp only [← List.length_eq_zero_iff] at ht; omega
  have a := step_tile M start d k _ (.outward .reset) (arm_here d k xs ys s)
    (w := .farther .reset) (z := .tile ys.head? ys.head?)
    (by cases xs <;> cases ys <;> first | rfl | simp at ht)
  rw [unroll] at a
  have c := restore d (k+1) (update s (.arm d k) (.tile ys.head? ys.head?)) xs.tail ys.tail
  have f := step_tile_keep M start d k
    (arm d (k+1) ys.tail ys.tail (update s (.arm d k) (.tile ys.head? ys.head?)))
    (.inward .restored) (x := ys.head?) (y := ys.head?) (w := .nearer .restored)
    (by simp [arm,show ¬k+1 ≤ k by omega]) rfl
  rw [arm_eq d k ys ys s]
  rw [show 2*max xs.length ys.length+1 = 1+(2*max xs.tail.length ys.tail.length+1)+1 by
    simp only [List.length_tail] at *;omega]
  exact (a.join (by trivial) c).join (by trivial) f
termination_by max xs.length ys.length

/-- Logical contents at an exposed checkpoint. The two lists describe what
is laid out on the arms, not data available to the controller. -/
structure Deck (n : Nat) where
  q : Fin n
  read : Bool
  left : List Bool
  right : List Bool
deriving DecidableEq

def Deck.head (u : Deck n) (i : Bool) : Head n := ⟨u.q,u.read,i⟩
def Deck.move (u : Deck n) (a : Cocke.Action n) : Deck n :=
  if a.left then ⟨a.next,u.left.head?.getD false,u.left.tail,a.write::u.right⟩
  else ⟨a.next,u.right.head?.getD false,a.write::u.left,u.right.tail⟩

def step (u : Deck n) : Option (Deck n) := (M u.q u.read).map u.move

variable (root : Deck n)

def board (h : Head n) (l r : List Bool) : Store n
  | .hub => .control h
  | .arm false j => .tile l[j]? root.left[j]?
  | .arm true j => .tile r[j]? root.right[j]?

def store (s : Deck n × Bool) := board root (s.1.head s.2) s.1.left s.1.right
abbrev plant := circuit M (root.head false)

theorem board_left (h : Head n) (l r : List Bool) :
    arm false 0 l root.left (board root h [] r) = board root h l r := by
  funext z
  cases z with
  | hub => rfl
  | arm d j => cases d <;> simp [arm,board]

theorem board_right (h : Head n) (l r : List Bool) :
    arm true 0 r root.right (board root h l []) = board root h l r := by
  funext z
  cases z with
  | hub => rfl
  | arm d j => cases d <;> simp [arm,board]

theorem controller (h h' : Head n) (l r : List Bool) (p : Port) (w : Wire)
    (step : hubVisit M (root.head false) h p = some (w,.control h')) :
    Path (plant M root) (.inlet .hub p) (board root h l r) (wire .hub w)
      (board root h' l r) 1 := by
  have hs : update (board root h l r) .hub (.control h') = board root h' l r := by
    funext z
    cases z with
    | hub => rfl
    | arm d j => cases d <;> rfl
  rw [← hs]
  exact .one (cross_wire _ _ _ _ _ _ step)

/-- The first reset arm can be shorter than the template or longer. -/
theorem reset_path (s : Deck n × Bool) (i : Bool) (hi : i ≠ s.2) :
    Path (plant M root) (gate i) (store root s) (.exit ()) (store root (root,false))
      (2 * (max s.1.left.length root.left.length + max s.1.right.length root.right.length)+5) := by
  let h := s.1.head s.2
  have a := controller M root h h s.1.left s.1.right (.gate i)
    (.launch false .reset) (by simp [hubVisit,h,Deck.head,hi])
  have b := restore M (root.head false) false 0 (board root h [] s.1.right)
    s.1.left root.left
  rw [board_left,board_left] at b
  have c := controller M root h h root.left s.1.right (.landed false .restored)
    (.launch true .reset) rfl
  have e := restore M (root.head false) true 0 (board root h root.left [])
    s.1.right root.right
  rw [board_right,board_right] at e
  have f := controller M root h (root.head false) root.left root.right
    (.landed true .restored) .exit rfl
  have p := (((a.join (by trivial) b).join (by trivial) c).join (by trivial) e).join (by trivial) f
  rw [show 2 * (max s.1.left.length root.left.length + max s.1.right.length root.right.length)+5 = 1+(2 * max s.1.left.length root.left.length+1)+1+(2 * max s.1.right.length root.right.length+1)+1 by omega]; exact p

theorem move_path (s : Deck n) (i : Bool) (a : Cocke.Action n) (act : M s.q s.read = some a) :
    Path (plant M root) (gate i) (store root (s,i)) (gate i) (store root (s.move a,!i))
      (2*(s.left.length+s.right.length)+5) := by
  let h : Head n := ⟨a.next,false,!i⟩
  have first := controller M root (s.head i) h s.left s.right (.gate i)
    (.launch a.left (.push a.write)) (by simp [hubVisit,Deck.head,act,h])
  cases dir : a.left with
  | true =>
    rw [dir] at first
    have b := push M (root.head false) true 0 (board root h s.left []) s.right root.right a.write
    rw [board_right,board_right] at b
    have c := controller M root h h s.left (a.write::s.right)
      (.landed true .pushed) (.launch false .pop) rfl
    have e := pop M (root.head false) false 0 (board root h [] (a.write::s.right)) s.left root.left
    rw [board_left,board_left] at e
    have f := controller M root h {h with read := s.left.head?.getD false} s.left.tail
      (a.write::s.right) (.landed false (.popped s.left.head?)) (.again i) (by simp [hubVisit,h])
    have p := (((first.join (by trivial) b).join (by trivial) c).join (by trivial) e).join (by trivial) f
    simp only [store,Deck.move,dir,↓reduceIte]
    rw [show 2*(s.left.length+s.right.length)+5=1+(2*s.right.length+1)+1+(2*s.left.length+1)+1 by omega]; exact p
  | false =>
    rw [dir] at first
    have b := push M (root.head false) false 0 (board root h [] s.right) s.left root.left a.write
    rw [board_left,board_left] at b
    have c := controller M root h h (a.write::s.left) s.right
      (.landed false .pushed) (.launch true .pop) rfl
    have e := pop M (root.head false) true 0 (board root h (a.write::s.left) []) s.right root.right
    rw [board_right,board_right] at e
    have f := controller M root h {h with read := s.right.head?.getD false} (a.write::s.left)
      s.right.tail (.landed true (.popped s.right.head?)) (.again i) (by simp [hubVisit,h])
    have p := (((first.join (by trivial) b).join (by trivial) c).join (by trivial) e).join (by trivial) f
    simp only [store,Deck.move,dir,Bool.false_eq_true,↓reduceIte]
    rw [show 2*(s.left.length+s.right.length)+5=1+(2*s.left.length+1)+1+(2*s.right.length+1)+1 by omega]; exact p

theorem halt_path (s : Deck n) (i : Bool) (halt : M s.q s.read = none) :
    Path (plant M root) (gate i) (store root (s,i)) (gate (!i)) (store root (s,i)) 1 :=
  controller M root (s.head i) (s.head i) s.left s.right (.gate i) (.again (!i))
    (by simp [hubVisit,Deck.head,halt])

def entrance (i : Bool) : Site × Port := (.hub,.gate i)
def loc := SelectiveOperational.publicPos (E := Unit) entrance

theorem row_path (s : Deck n × Bool) (i : Bool) :
    let t := BoundaryAlternator.row (step M) root i s
    ∃ k, Path (plant M root) (gate i) (store root s) (loc t.1) (store root t.2) k := by
  rcases s with ⟨u,b⟩
  by_cases e : i=b
  · subst b
    cases h : M u.q u.read with
    | none =>
      simp only [BoundaryAlternator.row,step,h,Option.map_none,↓reduceIte]
      exact ⟨1,halt_path M root u i h⟩
    | some a =>
      simp only [BoundaryAlternator.row,step,h,Option.map_some,↓reduceIte]
      exact ⟨_,move_path M root u i a h⟩
  · simp only [BoundaryAlternator.row,e,↓reduceIte]
    exact ⟨_,reset_path M root _ i e⟩

#print axioms push
#print axioms pop
#print axioms restore
#print axioms row_path
end PriorArt.BoundaryLocal
