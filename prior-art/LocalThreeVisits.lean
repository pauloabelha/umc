import LocalRoute

/-! Two states and three visits. An instruction has a private load port
and a public tick. At most one tick is effective on an encoded store.
A single private memory visit performs the source read or write. -/
namespace PriorArt.ShortCalls.ThreeVisits
open Network Table Pulse OperationalQuotient SelectiveResidual SelectiveOperational

inductive Site (I : Type)
  | goal | bit (i : I) | relay (a : Op I)
  deriving DecidableEq

inductive Private (I : Type)
  | load (a : Op I) | exec (a : Op I)

variable {I : Type}
abbrev Store (I : Type) := Site I → Bool

def cell : Op I → I
  | .read i | .write i _ => i

def owner : Inlet (Op I) (Private I) → Site I
  | .inl none => .goal
  | .inl (some a) | .inr (.load a) => .relay a
  | .inr (.exec a) => .bit (cell a)

def out : Dest I → Wire (Private I)
  | .dead => .exit
  | .goal => .goal
  | .jump a => .send (.load a)

variable (g : Program I)

def execute : Op I → Bool → Bool × Dest I
  | .read i, b => (b,g.branch i b)
  | .write i b, _ => (b,g.afterWrite i b)

def table : Table (Site I) Bool (Op I) (Private I) where
  site := owner
  row
    | .inl none, b => (b,.exit)
    | .inl (some a), true => (false,.send (.exec a))
    | .inl (some _), false => (false,.exit)
    | .inr (.load _), _ => (true,.exit)
    | .inr (.exec a), b => ((execute g a b).1,out (execute g a b).2)
  goal _ := rfl

variable [DecidableEq I]

def send (s : Store I) : Dest I → Store I × Bool
  | .goal => (s,true)
  | .dead => (s,false)
  | .jump a => (update s (.relay a) true,false)

def pulse : Pulse (Store I) (Op I) where
  tick s a :=
    if s (.relay a) then
      let op := execute g a (s (.bit (cell a)))
      send (update (update s (.relay a) false) (.bit (cell a)) op.1) op.2
    else (s,false)

theorem delivery {i s b d} (e : (table g).row i (s ((table g).site i)) =
    (b,out d)) : (table g).Route 2 i s (send (update s ((table g).site i) b) d) := by
  cases d with
  | dead => exact .exit e
  | goal => exact .goal e
  | jump a => exact .next e (.exit rfl)

/-- Verifies the all-store route bound independently of simulation invariants. -/
theorem realizes : (table g).Realizes (pulse g) 3 := by
  intro s a
  cases e : s (.relay a) with
  | false =>
    have h := Table.Route.exit (T := table g) (n := 2) (s := s) (i := .inl (some a))
      (b := s (.relay a)) (by simp [table,owner,e])
    change (table g).Route _ _ _ (update s (.relay a) (s (.relay a)),false) at h
    rw [update_same] at h
    simpa [pulse,e] using h
  | true =>
    simp only [pulse,e,if_true]
    refine .next (h := .exec a) (b := false) (by simp [table,owner,e]) ?_
    apply delivery
    simp [table,owner,update]

def idle (m : I → Bool) : Store I
  | .bit i => m i
  | _ => false

def ready (m : I → Bool) (a : Op I) := update (idle m) (.relay a) true

theorem idle_inert (m : I → Bool) : (pulse g).Inert (idle m) := by
  intro a
  simp [result,pulse,idle]

theorem clear (m : I → Bool) (a : Op I) :
    update (ready m a) (.relay a) false = idle m := by
  funext j
  by_cases e : j = .relay a <;> simp [ready,update,e,idle]

theorem memory_write (m : I → Bool) (a : Op I) :
    update (idle m) (.bit (cell a)) (execute g a (m (cell a))).1 =
      idle (Program.memory m a) := by
  cases a with
  | read i => exact update_same (idle m) (.bit i)
  | write i b => funext j; cases j <;> simp [idle,execute,Program.memory,cell,update]

theorem effective (m : I → Bool) (a : Op I) :
    (pulse g).result (ready m a) a =
      encode ready idle (Program.memory m a) (g.next m a) := by
  have bit : ready m a (.bit (cell a)) = m (cell a) := by simp [ready,update,idle]
  have dest : (execute g a (m (cell a))).2 = g.next m a := by cases a <;> rfl
  have hot : ready m a (.relay a) = true := update_at _ _ _
  simp only [result,pulse,hot,if_true,bit,clear,memory_write,dest]
  cases g.next m a <;> rfl

theorem simulation : (pulse g).Simulates g ready idle where
  halt := idle_inert g
  route m a := by
    apply Chain.last
    refine ⟨⟨a,effective g m a⟩,?_⟩
    intro b
    by_cases e : b = a
    · subst b; exact Or.inl (effective g m a)
    · exact Or.inr (Or.inl (by simp [result,pulse,ready,update,e,idle]))

theorem quotient_iff_not_wins (m : I → Bool) (a : Op I) (r : Option (Op I) → Bool) :
    (∀ h, wrappedQuotient (table g).circuit (table g).entry (fun _ => false) r (ready m a) h ↔
      Legal (strict (table g).circuit (table g).entry) (ready m a) h) ↔
    ¬g.Wins m (.jump a) :=
  ((table g).quotient_safe_iff (pulse g) 2 (realizes g) _ _).trans
    ((pulse g).simulation_safe_iff g ready idle (simulation g) m a)

end PriorArt.ShortCalls.ThreeVisits
