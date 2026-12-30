import Tableau

/-!
A deterministic Turing machine with a semi-infinite tape. Squares are
numbered from zero. There is one head, initially on square zero, and every
square is blank. A missing instruction halts. A left move attempted at
square zero is a nonhalting blockage. Halts explicitly requires that every
earlier transition was enabled, so a blocked trace cannot witness halting.

The local diagram uses one tape letter and an optional head state per square.
The reduction proves an equivalence with halting in this model. It does not
formalise the general theorem that the Turing machine halting problem is
undecidable.
-/
namespace Machine

structure Instr (Q G : Type) where
  write : G
  right : Bool
  next : Q
deriving DecidableEq

structure TM (Q G : Type) where
  states : List Q
  letters : List G
  allStates : ∀ q, q ∈ states
  allLetters : ∀ a, a ∈ letters
  start : Q
  blank : G
  code : Q → G → Option (Instr Q G)

structure Config (Q G : Type) where
  head : Nat
  state : Q
  tape : Nat → G

variable {Q G : Type} (M : TM Q G)

def action (c : Config Q G) := M.code c.state (c.tape c.head)
def Enabled (c : Config Q G) (i : Instr Q G) : Prop := i.right=true ∨ 0<c.head

def move (c : Config Q G) (i : Instr Q G) : Config Q G where
  head := if i.right then c.head+1 else c.head-1
  state := i.next
  tape x := if x=c.head then i.write else c.tape x

def run : Nat → Config Q G
  | 0 => ⟨0,M.start,fun _ => M.blank⟩
  | t+1 =>
    let c := run t
    match action M c with
    | none => c
    | some i => move c i

def CanMove (t : Nat) :=
  ∃ i, action M (run M t) = some i ∧ Enabled (run M t) i

def Halts : Prop :=
  ∃ t, action M (run M t) = none ∧ ∀ s, s<t → CanMove M s

theorem distance (t : Nat) : (run M t).head ≤ t := by
  induction t with
  | zero => simp [run]
  | succ t ih =>
    rw [run]
    cases action M (run M t) with
    | none => exact Nat.le_succ_of_le ih
    | some i => simp only [move]; split <;> omega

abbrev Square (Q G : Type) := G × Option Q

def mark (c : Config Q G) (x : Nat) : Square Q G :=
  (c.tape x, if x=c.head then some c.state else none)

def read (p : Square Q G) := p.2.bind fun q => M.code q p.1

def permitted (l : Option (Square Q G)) (p : Square Q G) (r : Option (Square Q G)) :=
  match p.2 with
  | none => true
  | some q =>
    match M.code q p.1 with
    | none => false
    | some i => if i.right then r.isSome else l.isSome

def send (p : Option (Square Q G)) (dir : Bool) :=
  match p.bind (read M) with
  | none => none
  | some i => if i.right=dir then some i.next else none

def update (l : Option (Square Q G)) (p : Square Q G) (r : Option (Square Q G)) :
    Square Q G :=
  (match read M p with | none => p.1 | some i => i.write,
   match send M l true with | some q => some q | none => send M r false)

variable [DecidableEq Q] [DecidableEq G]

def rules : Tableau.Rules (Square Q G) where
  alphabet := M.letters.flatMap fun a => (none :: M.states.map some).map fun s => (a,s)
  all := by
    rintro ⟨a,s⟩
    refine List.mem_flatMap.mpr ⟨a,M.allLetters _,List.mem_map.mpr ⟨s,?_,rfl⟩⟩
    cases s <;> simp [M.allStates]
  default := (M.blank,none)
  initial l p _ := decide (p = (M.blank,if l.isSome then none else some M.start))
  step l p r u := permitted M l p r && decide (u = update M l p r)
  terminal _ p _ := decide (read M p = none)

def L (c : Config Q G) (x : Nat) := if x=0 then none else some (mark c (x-1))
def R (c : Config Q G) (w x : Nat) := if x+1<w then some (mark c (x+1)) else none

def Fits (w : Nat) (c : Config Q G) (i : Instr Q G) :=
  if i.right then c.head+1<w else 0<c.head

variable {c : Config Q G} {i : Instr Q G} {w : Nat}

omit [DecidableEq Q] [DecidableEq G] in
theorem permission :
    permitted M (L c c.head) (mark c c.head) (R c w c.head) = true ↔
      ∃ i, action M c = some i ∧ Fits w c i := by
  simp only [permitted,mark,↓reduceIte,L,R,action]
  cases a : M.code c.state (c.tape c.head) with
  | none => simp
  | some i =>
    cases he : i.right
    · by_cases h : c.head=0 <;> simp [Fits,h,he] <;> omega
    · by_cases h : c.head+1<w <;> simp [Fits,h,he]

omit [DecidableEq Q] [DecidableEq G] in
theorem permit_all (ha : action M c = some i) (fit : Fits w c i) (x : Nat) :
    permitted M (L c x) (mark c x) (R c w x) = true := by
  by_cases e : x=c.head
  · subst x
    exact (permission M).mpr ⟨i,ha,fit⟩
  · simp [permitted,mark,e]

omit [DecidableEq Q] [DecidableEq G] in
theorem sendL (ha : action M c = some i) (x : Nat) :
    send M (L c x) true =
      if x=c.head+1 ∧ i.right=true then some i.next else none := by
  unfold action at ha
  by_cases e : x=c.head+1
  · subst x
    simp [L,send,mark,read,ha]
  · have ne : x≠0 → x-1≠c.head := by omega
    by_cases h : x=0
    · simp [L,send,h]
    · simp [L,send,read,mark,h,ne h,e]

omit [DecidableEq Q] [DecidableEq G] in
theorem sendR (ha : action M c = some i) (bound : c.head<w) (x : Nat) :
    send M (R c w x) false =
      if x+1=c.head ∧ i.right=false then some i.next else none := by
  unfold action at ha
  by_cases e : x+1=c.head
  · simp [R,send,mark,read,e,bound,ha]
  · by_cases h : x+1<w <;> simp [R,send,read,mark,h,e]

omit [DecidableEq Q] [DecidableEq G] in
theorem synchronized (ha : action M c = some i) (fit : Fits w c i)
    (bound : c.head<w) (x : Nat) :
    update M (L c x) (mark c x) (R c w x) = mark (move c i) x := by
  rw [update,sendL M ha,sendR M ha bound]
  apply Prod.ext
  · unfold action at ha
    by_cases e : x=c.head <;> simp [mark,move,read,e,ha]
  · cases h : i.right
    · have pos : 0<c.head := by simpa [Fits,h] using fit
      have eq : x+1=c.head ↔ x=c.head-1 := by omega
      simp [mark,move,h,eq]
    · by_cases e : x=c.head+1 <;> simp [mark,move,h,e]

def Agree (f : Tableau.Diagram (Square Q G)) (w y : Nat) (c : Config Q G) : Prop :=
  ∀ x, x<w → f x y = mark c x

variable {f : Tableau.Diagram (Square Q G)} {y : Nat}

omit [DecidableEq Q] [DecidableEq G] in
theorem look (h : Agree f w y c) {x : Nat} (hx : x<w) :
    Tableau.left f x y = L c x ∧ Tableau.right f w x y = R c w x := by
  constructor
  · by_cases e : x=0
    · simp [Tableau.left,L,e]
    · simp [Tableau.left,L,e,h _ (show x-1<w by omega)]
  · by_cases e : x+1<w
    · simp [Tableau.right,R,e,h _ e]
    · simp [Tableau.right,R,e]

theorem start_iff {x y : Nat} :
    (rules M).initial (Tableau.left f x y) (f x y) (Tableau.right f w x y) = true ↔
      f x y = mark (run M 0) x := by
  by_cases e : x=0 <;> simp [mark,run,rules,Tableau.left,e]

theorem terminal_iff (h : Agree f w y c) (bound : c.head<w) :
    (∀ x, x<w →
    (rules M).terminal (Tableau.left f x y) (f x y) (Tableau.right f w x y) = true) ↔
      action M c = none := by
  constructor
  · intro a
    simpa [rules,h _ bound,read,mark,action] using a c.head bound
  · intro a x hx
    unfold action at a
    by_cases e : x=c.head
    · subst x; simp [rules,h _ hx,read,mark,a]
    · simp [rules,h _ hx,read,mark,e]

theorem step_iff (h : Agree f w y c) (bound : c.head<w) :
    (∀ x, x<w →
       (rules M).step (Tableau.left f x y) (f x y) (Tableau.right f w x y) (f x (y+1)) = true) ↔
      ∃ i, action M c = some i ∧ Fits w c i ∧ Agree f w (y+1) (move c i) := by
  have eq (x : Nat) (hx : x<w) :
      (rules M).step (Tableau.left f x y) (f x y) (Tableau.right f w x y) (f x (y+1)) = true ↔
      permitted M (L c x) (mark c x) (R c w x) = true ∧
      f x (y+1) = update M (L c x) (mark c x) (R c w x) := by
    rw [(look h hx).1,(look h hx).2,h x hx]
    simp [rules]
  constructor
  · intro row
    have permit := ((eq c.head bound).mp (row c.head bound)).1
    obtain ⟨i,a,fit⟩ := (permission M).mp permit
    exact ⟨i,a,fit,fun x hx =>
      ((eq x hx).mp (row x hx)).2.trans (synchronized M a fit bound x)⟩
  · rintro ⟨i,a,fit,nxt⟩ x hx
    exact (eq x hx).mpr ⟨permit_all M a fit _, (nxt x hx).trans (synchronized M a fit bound x).symm⟩

omit [DecidableEq Q] [DecidableEq G] in
theorem advance {t : Nat} (a : action M (run M t) = some i) :
    run M (t+1) = move (run M t) i := by
  rw [run]
  simp only [a]

theorem forward : Halts M → Tableau.Accepts (rules M) := by
  rintro ⟨t,endRun,steps⟩
  let g : Tableau.Diagram (Square Q G) := fun x y => mark (run M y) x
  have all (y : Nat) : Agree g (t+1) y (run M y) := fun _ _ => rfl
  refine ⟨t+1,t+1,g,by omega,by omega,?_⟩
  intro x y hx hy
  have bound : (run M y).head<t+1 := Nat.lt_of_le_of_lt (distance M y) hy
  refine ⟨?_,?_,?_⟩
  · intro a; subst y; exact (start_iff M).mpr rfl
  · intro a
    have e : y=t := by omega
    subst y
    exact (terminal_iff M (all t) bound).mpr endRun x hx
  · intro a
    obtain ⟨i,go,can⟩ := steps y (by omega)
    have fit : Fits (t+1) (run M y) i := by
      have := distance M y
      unfold Fits
      split
      · omega
      · rename_i e; exact can.resolve_left e
    apply (step_iff M (all y) bound).mpr _ x hx
    refine ⟨i,go,fit,?_⟩
    rw [← advance M go]; exact all _

theorem backward : Tableau.Accepts (rules M) → Halts M := by
  rintro ⟨width,height,g,hw,hh,runOK⟩
  have good (t : Nat) (ht : t<height) :
      (run M t).head<width ∧ Agree g width t (run M t) ∧ ∀ s, s<t → CanMove M s := by
    induction t with
    | zero =>
      exact ⟨hw,fun x hx => (start_iff M).mp ((runOK x 0 hx hh).1 rfl),
        fun _ h => False.elim (Nat.not_lt_zero _ h)⟩
    | succ t ih =>
      have ht' : t<height := by omega
      obtain ⟨b,h,all⟩ := ih ht'
      obtain ⟨i,go,fit,agree⟩ := (step_iff M h b).mp
        (fun x hx => (runOK x t hx ht').2.2 ht)
      have pos : (move (run M t) i).head<width ∧ Enabled (run M t) i := by
        cases e : i.right <;> simp [move,Enabled,Fits,e] at fit ⊢ <;> omega
      rw [advance M go]
      refine ⟨pos.1,agree,?_⟩
      intro s hs
      by_cases e : s=t
      · subst s
        exact ⟨i,go,pos.2⟩
      · exact all s (by omega)
  obtain ⟨bound,h,all⟩ := good (height-1) (by omega)
  exact ⟨_,(terminal_iff M h bound).mp (fun x hx =>
    (runOK x _ hx (by omega)).2.1 (by omega)),all⟩

def compile := Tiles.compile (Tableau.problem (rules M))

/-- Exact many-one reduction from blank one-way tape halting to the
    existence of a finite complete legal execution of the production graph. -/
theorem reduction : Halts M ↔ Production.Drains (Production.graph (compile M)) :=
  Iff.trans ⟨forward M,backward M⟩ (Tableau.reduction (rules M))

#print axioms reduction
end Machine
