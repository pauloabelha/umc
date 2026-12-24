import LocalRoute

/-! Three states and two visits. Read guesses use complementary test sites.
Each of two serial writers has an idle, pending and done state. The proof
allows every public scheduler choice including bad guesses, and arbitrary
stores for the visit bound. -/
namespace PriorArt.ShortCalls.ThreeStates
open Network Table Pulse OperationalQuotient SelectiveResidual SelectiveOperational

inductive Trit | off | on | busy
open Trit

inductive Site (I : Type)
  | goal | reader (i : I) | test (i : I) (bit : Bool)
  | writer (i : I) (value side : Bool)
  deriving DecidableEq

inductive Action (I : Type)
  | guess (i : I) (bit : Bool)
  | emit (i : I) (bit : Bool)
  | write (i : I) (value side : Bool)
  deriving DecidableEq

inductive Private (I : Type)
  | load (a : Op I)
  | second (i : I) (value : Bool)
  | probe (i : I) (bit : Bool)
  | set (i : I) (value side : Bool)

variable {I : Type}
abbrev Store (I : Type) := Site I → Trit

def owner : Action I → Site I
  | .guess i _ => .reader i
  | .emit i b => .test i b
  | .write i b r => .writer i b r

def relay : Op I → Site I
  | .read i => .reader i
  | .write i b => .writer i b false

def receiver : Private I → Site I
  | .load a => relay a
  | .second i b => .writer i b true
  | .probe i b => .test i b
  | .set i _ r => .test i r

def out : Dest I → Wire (Private I)
  | .dead => .exit
  | .goal => .goal
  | .jump a => .send (.load a)

def value (b r : Bool) := if b = r then on else off

def accept : Private I → Trit → Trit
  | .load _, _ | .second _ _, _ => on
  | .probe _ _, on => busy
  | .probe _ _, t => t
  | .set _ b r, _ => value b r

variable (g : Program I)
def fire : Action I → Trit → Trit × Wire (Private I)
  | .guess i b, on => (off,.send (.probe i b))
  | .emit i b, busy => (on,out (g.branch i b))
  | .write i b r, on => (busy,.send (.set i b r))
  | .write i b false, busy => (off,.send (.second i b))
  | .write i b true, busy => (off,out (g.afterWrite i b))
  | _, t => (t,.exit)

def table : Table (Site I) Trit (Action I) (Private I) where
  site
    | .inl none => .goal
    | .inl (some a) => owner a
    | .inr p => receiver p
  row
    | .inl none, t => (t,.exit)
    | .inl (some a), t => fire g a t
    | .inr p, t => (accept p t,.exit)
  goal _ := rfl

variable [DecidableEq I]
def deliver (s : Store I) : Wire (Private I) → Store I × Bool
  | .exit => (s,false)
  | .goal => (s,true)
  | .send p => (update s (receiver p) (accept p (s (receiver p))),false)

def pulse : Pulse (Store I) (Action I) where
  tick s a :=
    let e := fire g a (s (owner a))
    deliver (update s (owner a) e.1) e.2

theorem realizes : (table g).Realizes (pulse g) 2 := by
  intro s a
  simp only [pulse]
  cases e : fire g a (s (owner a)) with
  | mk t w =>
    cases w with
    | exit => exact .exit e
    | goal => exact .goal e
    | send p => exact .next e (.exit rfl)

def idle (m : I → Bool) : Store I
  | .test i b => value (m i) b
  | _ => off

def ready (m : I → Bool) (a : Op I) := update (idle m) (relay a) on

def quiet (s : Store I) := ∀ a, fire g a (s (owner a)) = (s (owner a),.exit)

omit [DecidableEq I] in
theorem idle_quiet (m : I → Bool) : quiet g (idle m) := by
  intro a
  cases a with
  | guess => rfl
  | write _ _ r => cases r <;> rfl
  | emit i b => by_cases e : m i = b <;> simp [owner,idle,value,e,fire]

theorem unchanged {s : Store I} {a}
    (h : fire g a (s (owner a)) = (s (owner a),.exit)) :
    (pulse g).result s a = some s := by
  simp [result,pulse,h,deliver]

theorem inert {s : Store I} (h : quiet g s) : (pulse g).Inert s :=
  fun a => unchanged g (h a)

theorem unaffected {s : Store I} {j v a} (q : quiet g s) (e : owner a ≠ j) :
    (pulse g).result (update s j v) a = some (update s j v) := by
  apply unchanged
  rw [update_frame _ _ e]
  exact q a

theorem progress {s : Store I} {j v a d} (e : owner a = j)
    (h : fire g a v = (s j,d)) :
    (pulse g).result (update s j v) a =
      (if (deliver s d).2 then none else some (deliver s d).1) := by
  have clr : update (update s j v) j (s j) = s := by
    funext k; by_cases eq : k = j <;> simp [update,eq]
  simp only [result,pulse,e,update_at,h,clr]

theorem final_send {m : I → Bool} {j v a d} (e : owner a = j)
    (h : fire g a v = (idle m j,out d)) :
    (pulse g).result (update (idle m) j v) a = encode ready idle m d := by
  rw [progress g e h]
  cases d <;> rfl

theorem single {s : Store I} {j v a y} (q : quiet g s)
    (unique : ∀ b, owner b = j → b = a)
    (h : (pulse g).result (update s j v) a = y) :
    (pulse g).Forced (update s j v) y := by
  refine ⟨⟨a,h⟩,?_⟩
  intro b
  by_cases e : owner b = j
  · exact Or.inl ((unique b e).symm ▸ h)
  · exact Or.inr (Or.inl (unaffected g q e))

def reporting (m : I → Bool) (i : I) := update (idle m) (.test i (m i)) busy

omit [DecidableEq I] in
theorem test_true (m : I → Bool) (i : I) :
    idle m (.test i (m i)) = on := by simp [idle,value]

theorem probe (m : I → Bool) (i : I) (b : Bool) :
    (pulse g).result (ready m (.read i)) (.guess i b) =
      some (if m i = b then reporting m i else idle m) := by
  unfold ready
  rw [progress g (a := .guess i b) (d := .send (.probe i b)) (v := on)
      (s := idle m) (j := relay (.read i)) rfl rfl]
  by_cases e : m i = b
  · subst b
    simp [deliver,receiver,test_true,accept,reporting]
  · have h : idle m (.test i b) = off := by simp [idle,value,e]
    have same : update (idle m) (.test i b) off = idle m := by
      rw [← h,update_same]
    simp [deliver,receiver,h,accept,same,e]

theorem read_guess (m : I → Bool) (i : I) :
    (pulse g).Forced (ready m (.read i)) (some (reporting m i)) := by
  refine ⟨⟨.guess i (m i),by simp [probe]⟩,?_⟩
  intro a
  by_cases e : owner a = relay (.read i)
  · cases a with
    | guess k b =>
      have eq : k = i := by simpa [owner,relay] using e
      subst k
      by_cases correct : m i = b
      · exact Or.inl (by simp [probe,correct])
      · exact Or.inr (Or.inr ⟨idle m,by simp [probe,correct],inert g (idle_quiet g m)⟩)
    | emit | write => cases e
  · exact Or.inr (Or.inl (unaffected g (idle_quiet g m) e))

theorem read_emit (m : I → Bool) (i : I) :
    (pulse g).Forced (reporting m i) (encode ready idle m (g.branch i (m i))) := by
  apply single g (a := .emit i (m i)) (idle_quiet g m)
  · intro b
    cases b <;> simp [owner]
  · apply final_send g rfl
    rw [owner,test_true]; rfl

def partialMemory (m : I → Bool) (i : I) (b : Bool) :=
  update (idle m) (.test i false) (value b false)

theorem partial_quiet (m : I → Bool) (i : I) (b : Bool) :
    quiet g (partialMemory m i b) := by
  intro a
  unfold partialMemory
  by_cases e : owner a = .test i false
  · rw [e,update_at]
    cases a with
    | emit j r => cases b <;> rfl
    | guess | write => cases e
  · rw [update_frame _ _ e]; exact idle_quiet g m a

theorem both_writes (m : I → Bool) (i : I) (b : Bool) :
    update (partialMemory m i b) (.test i true) (value b true) = idle (update m i b) := by
  funext j
  cases j with
  | test k r =>
    by_cases e : k = i <;> cases r <;> simp [partialMemory,update,idle,e]
  | goal | reader | writer => simp [partialMemory,update,idle]

omit [DecidableEq I] in
theorem writer_unique (i : I) (b r : Bool) (a : Action I) :
    owner a = .writer i b r → a = .write i b r := by
  cases a <;> simp [owner]

theorem write_tick {s : Store I} (i : I) (b r : Bool) (q : quiet g s) :
    (pulse g).Forced (update s (.writer i b r) on)
      (some (update (update s (.test i r) (value b r)) (.writer i b r) busy)) := by
  apply single g q (writer_unique i b r)
  have swap : update (update s (.writer i b r) busy) (.test i r) (value b r) =
      update (update s (.test i r) (value b r)) (.writer i b r) busy := by
    funext x
    cases x <;> simp [update]
  have overwrite : update (update s (.writer i b r) on) (.writer i b r) busy =
      update s (.writer i b r) busy := by
    funext x
    by_cases e : x = .writer i b r <;> simp [update,e]
  simp only [result,pulse,owner,update_at,fire,deliver,receiver,accept,overwrite,swap]
  rfl

theorem handoff (m : I → Bool) (i : I) (b : Bool) :
    (pulse g).Forced (update (partialMemory m i b) (.writer i b false) busy)
      (some (update (partialMemory m i b) (.writer i b true) on)) := by
  apply single g (partial_quiet g m i b) (writer_unique i b false)
  rw [progress g (a := .write i b false) (d := .send (.second i b)) (v := busy)
      (s := partialMemory m i b) (j := .writer i b false) rfl rfl]
  rfl

theorem write_finish (m : I → Bool) (i : I) (b : Bool) :
    (pulse g).Forced (update (idle m) (.writer i b true) busy)
      (encode ready idle m (g.afterWrite i b)) := by
  apply single g (idle_quiet g m) (writer_unique i b true)
  exact final_send g rfl rfl

theorem simulation : (pulse g).Simulates g ready idle where
  halt m := inert g (idle_quiet g m)
  route m a := by
    cases a with
    | read i => exact .cons (read_guess g m i) (.last (read_emit g m i))
    | write i b =>
      have second := write_tick g i b true (partial_quiet g m i b)
      rw [both_writes] at second
      exact .cons (write_tick g i b false (idle_quiet g m))
        (.cons (handoff g m i b) (.cons second (.last (write_finish g (update m i b) i b))))

theorem quotient_iff_not_wins (m : I → Bool) (a : Op I) (r : Option (Action I) → Trit) :
    (∀ h, wrappedQuotient (table g).circuit (table g).entry (fun _ => false) r (ready m a) h ↔
      Legal (strict (table g).circuit (table g).entry) (ready m a) h) ↔
    ¬g.Wins m (.jump a) :=
  ((table g).quotient_safe_iff (pulse g) 1 (realizes g) _ _).trans
    ((pulse g).simulation_safe_iff g ready idle (simulation g) m a)
end PriorArt.ShortCalls.ThreeStates
