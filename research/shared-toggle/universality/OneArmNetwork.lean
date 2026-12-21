import OneArm
import Full
import Direct

/-!
# Replacing every switch, down to individual contacts

Each leaf of the original bank now holds a tuple of separate rockers.
There is no reset at the boundary and no scheduler. In particular a raw
halt may be observed with *any* store. The reverse implication will
recover the complete encoding at that instant.
-/

open FixedNeighbor FixedNeighbor.SignedReplay
namespace OneArm

variable {V C T : Type} [DecidableEq V] [DecidableEq C]

/-- A port is the join just before the first contact or the terminal.
    Between contacts the marble may still be inside a local circuit. -/
inductive Point (V C T : Type) where
  | port (p : Pos C T)
  | inside (cell : C) (site : Nat) (feed : Inlet V)

abbrev Image (V C : Type) := C → Tree (Bits V)

private def mapTree (f : α → β) : Tree α → Tree β
  | .leaf a => .leaf (f a)
  | .node l r => .node (mapTree f l) (mapTree f r)

def install (d : Circuit V) (s : Store C) : Image V C :=
  fun c => mapTree d.load (s c)

def inspect (d : Circuit V) (s : Image V C) : Store C :=
  fun c => mapTree (fun a => a d.main) (s c)

variable {d : Circuit V} {B : Nat} {w : Wire C T}

omit [DecidableEq C] in
theorem recover (ok : Realizes d B) (s : Store C) : inspect d (install d s) = s := by
  funext c
  unfold inspect install
  induction s c with
  | leaf b => simp [mapTree, ok.read]
  | node l r ih jh => simp [mapTree, ih, jh]

omit [DecidableEq V] in
private theorem load_read (d : Circuit V) (t : Bank) (r i : Nat) :
    (mapTree d.load t).read r i = d.load (t.read r i) := by
  induction t generalizing r i with
  | leaf => rfl
  | node l u ih jh => simp only [mapTree, Tree.read]; split <;> simp [ih,jh]

omit [DecidableEq V] in
private theorem load_put (d : Circuit V) (t : Bank) (r i : Nat) (b : Bool) :
    (mapTree d.load t).put r i (d.load b) = mapTree d.load (t.put r i b) := by
  induction t generalizing r i with
  | leaf => rfl
  | node l u ih jh => simp only [mapTree, Tree.put]; split <;> simp [mapTree,ih,jh]

private def get (s : Image V C) (c : C) (i : Nat) := (s c).read 1024 i
private def put (s : Image V C) (c : C) (i : Nat) (a : Bits V) : Image V C :=
  fun u => if u = c then (s c).put 1024 i a else s u

omit [DecidableEq V] in
private theorem get_put (s : Image V C) (c : C) (i : Nat) (a : Bits V) :
    get (put s c i a) c i = a := by
  suffices ∀ (t : Tree (Bits V)) (r j : Nat), (t.put r j a).read r j = a by
    simpa [get, put] using this (s c) 1024 i
  intro t r j
  induction t generalizing r j with
  | leaf => rfl
  | node l u ih jh => by_cases e : j < r <;> simp [Tree.put,Tree.read,e,ih,jh]

omit [DecidableEq V] in
private theorem put_put (s : Image V C) (c : C) (i : Nat) (a b : Bits V) :
    put (put s c i a) c i b = put s c i b := by
  have twice (t : Tree (Bits V)) (r j : Nat) :
      (t.put r j a).put r j b = t.put r j b := by
    induction t generalizing r j with
    | leaf => rfl
    | node l u ih jh => by_cases e : j < r <;> simp [Tree.put,e,ih,jh]
  funext u
  by_cases h : u = c <;> simp [put, h, twice]

omit [DecidableEq V] in
private theorem install_put (d : Circuit V) (s : Store C) (c : C) (i : Nat) (b : Bool) :
    put (install d s) c i (d.load b) =
      install d (replace s c ((s c).put 1024 i b)) := by
  funext u
  by_cases h : u = c <;> simp [put, install, h, load_put]

/-- One impact followed by its fixed connection. The incoming port does
    not survive the impact. Only the selected outgoing wire is followed. -/
def contact (d : Circuit V) (w : Wire C T) (c : C) (i : Nat) (f : Inlet V)
    (s : Image V C) : Point V C T × Image V C :=
  let (q, a) := hit d f (get s c i)
  let next := match q with
    | .next v feed => Point.inside c i (v,feed)
    | .out e => .port (w c i e)
  (next, put s c i a)

def move (d : Circuit V) (w : Wire C T) :
    Point V C T → Image V C → Option (Point V C T × Image V C)
  | .port (.terminal _), _ => none
  | .port (.inlet c p), s => some (contact d w c (p / 2) (d.enter (p % 2 == 1)) s)
  | .inside c i f, s => some (contact d w c i f s)

def run (d : Circuit V) (w : Wire C T) :
    Nat → Point V C T → Image V C → Option (Point V C T × Image V C)
  | 0, p, s => some (p,s)
  | k+1, p, s => (move d w p s).bind fun z => run d w k z.1 z.2

/-- Open the box at any contact. The proof never replaces the contents
    of a finished circuit by a prescribed clean state. -/
private theorem splice {k : Nat} {f : Inlet V} {a b : Bits V} {e : Nat}
    (localRun : walk d (k+1) f a = some (e,b))
    (w : Wire C T) (s : Image V C) (c : C) (i : Nat) (h : get s c i = a) :
    let z := contact d w c i f s
    run d w k z.1 z.2 = some (.port (w c i e), put s c i b) := by
  induction k generalizing f a s with
  | zero =>
    obtain ⟨q,t,hq⟩ : ∃ q t, hit d f a = (q,t) := ⟨_,_,rfl⟩
    rw [walk, hq] at localRun
    cases q with
    | next => cases localRun
    | out =>
      cases localRun
      simp only [contact, h, hq, run]
  | succ k ih =>
    obtain ⟨q,t,hq⟩ : ∃ q t, hit d f a = (q,t) := ⟨_,_,rfl⟩
    cases q with
    | out => rw [walk, hq] at localRun; cases localRun
    | next v x =>
      rw [walk, hq] at localRun
      have tail := ih (f := (v,x)) (a := t) localRun (put s c i t) (get_put s c i t)
      rw [put_put] at tail
      simp only [contact, h, hq, run, move, Option.bind_some]
      exact tail

theorem passage (ok : Realizes d B) {p q : Pos C T} {s t : Store C}
    (h : step w p s = some (q,t)) :
    ∃ k, 0 < k ∧ k ≤ B ∧ run d w k (.port p) (install d s) = some (.port q, install d t) := by
  cases p with
  | terminal => cases h
  | inlet c p =>
    simp only [step, Option.some.injEq, Prod.mk.injEq] at h
    obtain ⟨rfl,rfl⟩ := h
    obtain ⟨k,pos,le,path⟩ := ok.run (p % 2 == 1) ((s c).read 1024 (p/2))
    cases k with
    | zero => exact (Nat.lt_irrefl _ pos).elim
    | succ n =>
      have eq := splice path w (install d s) c (p/2) (load_read _ _ _ _)
      rw [install_put] at eq
      exact ⟨_, pos, le, eq⟩

private theorem split_run {k : Nat} {p q : Point V C T} {s t : Image V C}
    (h : run d w k p s = some (q,t)) (j : Nat) :
    run d w (k+j) p s = run d w j q t := by
  induction k generalizing p s with
  | zero =>
    cases h
    rw [Nat.zero_add]
  | succ k ih =>
    rw [Nat.succ_add, run]
    rw [run] at h
    cases e : move d w p s with
    | none => rw [e] at h; cases h
    | some z =>
      rw [e] at h
      exact ih h

/-- If the marble has reached a sink, a longer trajectory is impossible.
    Every unfinished passage is therefore too early to witness a halt. -/
private theorem before_sink {k j : Nat} {p q : Point V C T} {s t u : Image V C}
    {e : T} (done : run d w k p s = some (.port (.terminal e),t))
    (part : run d w j p s = some (q,u)) : j ≤ k := by
  apply Nat.le_of_not_lt
  intro early
  obtain ⟨m,hm⟩ : ∃ m, j = k+(m+1) := ⟨j-k-1, by omega⟩
  rw [hm, split_run done] at part
  cases part

theorem simulate (ok : Realizes d B) {n : Nat} {p q : Pos C T} {s t : Store C}
    (path : Steps w n p s q t) :
    ∃ k, n ≤ k ∧ k ≤ B*n ∧ run d w k (.port p) (install d s) = some (.port q, install d t) := by
  induction path with
  | nil => exact ⟨0, Nat.le_refl _, Nat.zero_le _, rfl⟩
  | @more n p s q u z t h _ ih =>
    obtain ⟨k,pos,le,first⟩ := passage ok h
    obtain ⟨j,lo,hi,rest⟩ := ih
    refine ⟨k+j, by omega, by rw [Nat.mul_succ]; omega, ?_⟩
    rw [split_run first, rest]

theorem reflect (ok : Realizes d B) {k : Nat} {p : Pos C T} {s : Store C}
    {e : T} {t : Image V C}
    (done : run d w k (.port p) (install d s) = some (.port (.terminal e),t)) :
    ∃ n u, Steps w n p s (.terminal e) u ∧ t = install d u := by
  induction k using Nat.strongRecOn generalizing p s with
  | ind k ih =>
    cases p with
    | terminal x =>
      cases k with
      | zero => cases done; exact ⟨_, _, .nil _ _, rfl⟩
      | succ => cases done
    | inlet c port =>
      have first : step w (.inlet c port) s =
          some (w c (port / 2) (outlet port (s c)), replace s c (changed port (s c))) := rfl
      obtain ⟨j,pos,_,early⟩ := passage ok first
      have le := before_sink done early
      rw [← Nat.add_sub_of_le le, split_run early] at done
      obtain ⟨_,u,path,last⟩ := ih (k-j) (by omega) done
      exact ⟨_,u,.more first path,last⟩

theorem observe (ok : Realizes d B) (w : Wire C T) (p : Pos C T) (s : Store C)
    (e : T) (P : Store C → Prop) :
    (∃ k t, run d w k (.port p) (install d s) = some (.port (.terminal e),t) ∧
      P (inspect d t)) ↔ ∃ n t, Steps w n p s (.terminal e) t ∧ P t := by
  constructor
  · rintro ⟨k,t,h,out⟩
    obtain ⟨n,u,path,rfl⟩ := reflect ok h
    rw [recover ok] at out
    exact ⟨n,u,path,out⟩
  · rintro ⟨n,t,h,out⟩
    obtain ⟨k,_,_,path⟩ := simulate ok h
    exact ⟨k,_,path,by rwa [recover ok]⟩

private theorem shorter {k j : Nat} {p q : Point V C T} {s t : Image V C}
    (h : run d w k p s = some (q,t)) (le : j ≤ k) :
    ∃ z u, run d w j p s = some (z,u) := by
  induction k generalizing p s j with
  | zero => cases Nat.eq_zero_of_le_zero le; exact ⟨_,_,rfl⟩
  | succ k ih =>
    cases j with
    | zero => exact ⟨_,_,rfl⟩
    | succ j =>
      rw [run] at h ⊢
      cases e : move d w p s with
      | none => rw [e] at h; cases h
      | some z =>
        rw [e] at h
        exact ih h (Nat.le_of_succ_le_succ le)

theorem unbounded (ok : Realizes d B) (w : Wire C T) (p : Pos C T) (s : Store C) :
    (∀ k, ∃ q t, run d w k (.port p) (install d s) = some (q,t)) ↔
    (∀ n, ∃ q t, Steps w n p s q t) := by
  constructor
  · intro live n
    induction n generalizing p s with
    | zero => exact ⟨_,_,.nil _ _⟩
    | succ n ih =>
      cases p with
      | terminal =>
        obtain ⟨_,_,impossible⟩ := live 1
        cases impossible
      | inlet c port =>
        have first : step w (.inlet c port) s =
            some (w c (port / 2) (outlet port (s c)), replace s c (changed port (s c))) := rfl
        obtain ⟨j,_,_,early⟩ := passage ok first
        obtain ⟨q,t,tail⟩ := ih _ _ (fun k => by
          obtain ⟨q,t,h⟩ := live (j+k)
          rw [split_run early] at h
          exact ⟨q,t,h⟩)
        exact ⟨q,t,.more first tail⟩
  · intro live k
    obtain ⟨q,t,path⟩ := live k
    obtain ⟨_,le,_,whole⟩ := simulate ok path
    exact shorter whole le

/-- A successful finite interval, with actual overflow ports. -/
def Board (d : Circuit V) (a : Start) (lo hi : Int) (y : Tape) : Prop :=
  lo ≤ a.lo ∧ a.hi ≤ hi ∧
  ∃ fit : Fits lo hi a.config, ∃ k t,
    run d (signedWire lo hi) k (.port (actualInlet a.config fit))
      (install d (initStore (load a.image))) = some (.port (.terminal .halt),t) ∧
    readTape (inspect d t) = y

theorem board_iff (ok : Realizes d B) (a : Start) (lo hi : Int) (y : Tape) :
    Board d a lo hi y ↔ BoardResult a lo hi y := by
  unfold Board BoardResult
  refine and_congr_right fun _ => and_congr_right fun _ => exists_congr fun _ => ?_
  exact observe ok _ _ _ _ (fun t => readTape t = y)

theorem extend (ok : Realizes d B) {a : Start} {l h lo hi : Int} {y : Tape}
    (run : Board d a l h y) (left : lo ≤ l) (right : h ≤ hi) :
    Board d a lo hi y :=
  (board_iff ok _ _ _ _).mpr (((board_iff ok _ _ _ _).mp run).extend left right)

open Seven
variable {n : Nat} (M : Cocke.Machine n) {t : Cocke.Ordinary.Config n} {r : Nat}

/-- One fixed wiring, with every shared switch replaced by independent
    one-arm rockers. Only the initial orientation depends on the input.
    Halt is a raw observation. No assumption about the final bits is needed. -/
def Universal (d : Circuit V) : Prop :=
  ∀ {m : Nat} (P : Cocke.Machine m) {u : Cocke.Ordinary.Config m} {i : Nat},
    Cocke.Ordinary.Bounded u i →
    let a := loadMachine P u i
    let go := fun k => run d lineWire k (.port (.inlet 0 13))
      (install d (lineStore a.config.tape))
    (stops P u ↔ ∃ k s, go k = some (.port (.terminal .halt),s)) ∧
    (∀ f, result P u f ↔ ∃ k s, go k = some (.port (.terminal .halt),s) ∧
      Decodes (lineRead (inspect d s)) (report f)) ∧
    (¬ stops P u ↔ ∀ k, ∃ z s, go k = some (z,s))

theorem universal (ok : Realizes d B) : Universal d := by
  intro m P u i bounded
  obtain ⟨start,halt,output,live⟩ := Seven.universal P bounded
  dsimp only
  rw [unbounded ok, ← live]
  simp only [UnboundedResult, start] at halt output
  refine ⟨?_, fun f => ?_, Iff.rfl⟩
  · rw [halt]
    constructor
    · rintro ⟨_,_,_,path,_⟩
      obtain ⟨k,_,_,h⟩ := simulate ok path
      exact ⟨k,_,h⟩
    · rintro ⟨k,s,h⟩
      obtain ⟨n,t,path,_⟩ := reflect ok h
      exact ⟨_,n,t,path,rfl⟩
  · rw [output, observe ok _ _ _ _ (fun s => Decodes (lineRead s) (report f))]
    constructor
    · rintro ⟨_,⟨j,s,path,rfl⟩,read⟩
      exact ⟨j,s,path,read⟩
    · rintro ⟨j,s,path,read⟩
      exact ⟨_,⟨j,s,path,rfl⟩,read⟩

theorem finite_universal (ok : Realizes d B) (b : Cocke.Ordinary.Bounded t r)
    (f : Cocke.Config n) :
    result M t f ↔ ∃ lo hi y, Board d (loadMachine M t r) lo hi y ∧
      readUniversal (sample y (hi.toNat + 1)) = some (report f) := by
  simp only [board_iff ok]
  exact Seven.finite_universal M b f

/-- The direct compiler also preserves absolute head position. -/
theorem direct (ok : Realizes d B) (c f : Cocke.Ordinary.Config n) :
    (∃ j, Cocke.Ordinary.Run M j c f ∧ M f.state (f.tape f.head) = none) ↔
      ∃ k s, run d (Direct.board M) k (.port (Direct.inlet c))
        (install d (Direct.memory c.tape)) =
        some (.port (Direct.sink f),s) ∧ Direct.inspect (inspect d s) = f.tape := by
  rw [Direct.universal]
  exact (observe ok _ _ _ _ (fun s => Direct.inspect s = f.tape)).symm

theorem Height.universal : Universal Height.circuit := OneArm.universal Height.correct
theorem Reset.universal : Universal Reset.circuit := OneArm.universal Reset.correct

#print axioms recover
#print axioms passage
#print axioms simulate
#print axioms reflect
#print axioms observe
#print axioms unbounded
#print axioms board_iff
#print axioms extend
#print axioms universal
#print axioms finite_universal
#print axioms direct
#print axioms Height.universal
#print axioms Reset.universal
end OneArm
