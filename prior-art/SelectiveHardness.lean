import BoundaryWrapper

/-! An explicit one-site transition table for vertex cover. The initial
state is fixed to neutral, not all stores. This is a discrete model; the
identity wrappers require no state. -/
namespace PriorArt.SelectiveHardness

inductive Store (E : Type)
  | neutral
  | low (e : E)
  | mid (e : E)
  | high (e : E)

inductive Input (V E : Type)
  | vertex (v : V)
  | select (e : E)
  | read

abbrev Loc (V E : Type) := Input V E ⊕ Bool

variable {V E : Type} [DecidableEq V]
variable (a b : E → V)
variable (distinct : ∀ e, a e ≠ b e)

def step (i : Input V E) (s : Store E) : Loc V E × Store E :=
  match i with
  | .select e => (.inr false,.low e)
  | .read => (.inr (match s with | .high _ => true | _ => false),s)
  | .vertex v =>
    match s with
    | .neutral => (.inr false,.neutral)
    | .low e => if v = a e then (.inl (.vertex v),.mid e) else (.inr false,.low e)
    | .mid e => if v = b e then (.inl (.vertex v),.high e)
      else if v = a e then (.inr false,.low e) else (.inr false,.mid e)
    | .high e => if v = b e then (.inr false,.mid e) else (.inr false,.high e)

/-- Completed crossings are exactly one visit, or two when the first
visit feeds back to an entrance. -/
def finish (i : Input V E) (s : Store E) : Loc V E × Store E :=
  match step a b i s with
  | (.inl j,t) => step a b j t
  | (.inr o,t) => (.inr o,t)

include distinct in
theorem finish_terminal (i : Input V E) (s : Store E) :
    ∃ o t, finish a b i s = (.inr o,t) := by
  cases i with
  | select e => exact ⟨false,.low e,rfl⟩
  | read => cases s <;> exact ⟨_,_,rfl⟩
  | vertex v =>
    cases s with
    | neutral => exact ⟨false,.neutral,rfl⟩
    | low e =>
      by_cases h : v = a e
      · subst v
        have ne := distinct e
        exact ⟨false,.low e,by simp [finish,step,ne]⟩
      · exact ⟨false,.low e,by simp [finish,step,h]⟩
    | mid e =>
      by_cases h : v = b e
      · subst v; exact ⟨false,.mid e,by simp [finish,step]⟩
      · by_cases g : v = a e
        · exact ⟨false,.low e,by subst v; simp [finish,step,distinct e]⟩
        · exact ⟨false,.mid e,by simp [finish,step,h,g]⟩
    | high e =>
      by_cases h : v = b e
      · exact ⟨false,.mid e,by simp [finish,step,h]⟩
      · exact ⟨false,.high e,by simp [finish,step,h]⟩

/-- Strict completed event or zero-visit inert observation. -/
inductive Strict : Store E → (Loc V E × Loc V E) → Store E → Prop
  | idle (p s) : Strict s (p,p) s
  | call (i s o t) (eq : finish a b i s = (.inr o,t)) :
      Strict s (.inl i,.inr o) t

/-- Partial stopping is possible only after a genuine feedback crossing
at an unwrapped vertex. This rule is derived from the table, not an
assertion of cover. The two-visit bound precludes longer paths. -/
inductive Ordinary (W : V → Prop) : Store E → (Loc V E × Loc V E) → Store E → Prop
  | strict (h : Strict a b s l t) : Ordinary W s l t
  | stopFeedback (v s t) (h : step a b (.vertex v) s = (.inl (.vertex v),t))
      (openPort : ¬ W v) :
      Ordinary W s (.inl (.vertex v),.inl (.vertex v)) t

inductive Trace (R : Store E → (Loc V E × Loc V E) → Store E → Prop) :
    Store E → List (Loc V E × Loc V E) → Store E → Prop
  | nil (s) : Trace R s [] s
  | cons (h : R s l t) (rs : Trace R t ls u) : Trace R s (l::ls) u

def Sound (W : V → Prop) : Prop :=
  ∀ ls t, Trace (Ordinary a b W) .neutral ls t →
    ∃ u, Trace (Strict a b) .neutral ls u

def Cover (W : V → Prop) : Prop := ∀ e, W (a e) ∨ W (b e)

def Low : Store E → Prop
  | .neutral | .low _ => True
  | _ => False

def Safe (W : V → Prop) : Store E → Prop
  | .neutral | .low _ => True
  | .mid e => ¬ W (a e)
  | .high _ => False

def Allowed (l : Loc V E × Loc V E) : Prop :=
  l.1=l.2 ∨ ∃ i, l=(.inl i,.inr false)

include distinct in
theorem finish_from_low (s : Store E) (i : Input V E) (h : Low s) :
    ∃ o t, finish a b i s = (.inr o,t) ∧ Low t ∧ o=false := by
  cases s with
  | neutral => cases i <;> exact ⟨_,_,rfl,by trivial,by simp⟩
  | low e =>
    cases i with
    | select f => exact ⟨false,.low f,rfl,by trivial,by simp⟩
    | read => exact ⟨false,.low e,rfl,by trivial,by simp⟩
    | vertex v =>
      by_cases hv : v=a e
      · subst v
        exact ⟨false,.low e,by simp [finish,step,distinct e],by trivial,by simp⟩
      · exact ⟨false,.low e,by simp [finish,step,hv],by trivial,by simp⟩
  | mid e => contradiction
  | high e => contradiction

include distinct in
theorem strict_low (s : Store E) (l t) (h : Strict a b s l t) (hl : Low s) :
    Low t ∧ Allowed l := by
  cases h with
  | idle p s => exact ⟨hl,Or.inl rfl⟩
  | call i s o t eq =>
    obtain ⟨o',t',heq,ht,hr⟩ := finish_from_low a b distinct s i hl
    rw [eq] at heq
    cases heq
    exact ⟨ht,Or.inr ⟨i,by rw [hr]⟩⟩

include distinct in
theorem realize_allowed (s : Store E) (l : Loc V E × Loc V E)
    (hs : Low s) (hl : Allowed l) :
    ∃ t, Strict a b s l t ∧ Low t := by
  rcases hl with h | ⟨i,rfl⟩
  · obtain ⟨x,y⟩ := l; change x=y at h; subst y
    exact ⟨s,.idle x s,hs⟩
  · obtain ⟨o,t,heq,ht,hr⟩ := finish_from_low a b distinct s i hs
    subst o
    exact ⟨t,.call _ _ _ _ heq,ht⟩

include distinct in
theorem ordinary_safe (W : V → Prop) (hc : Cover a b W)
    (s : Store E) (l t) (h : Ordinary a b W s l t) (hs : Safe a W s) :
    Safe a W t ∧ Allowed l := by
  cases h with
  | strict h =>
    cases h with
    | idle p s => exact ⟨hs,Or.inl rfl⟩
    | call i s o t eq =>
      cases s with
      | neutral =>
        have hlow : Low (Store.neutral : Store E) := trivial
        obtain ⟨ht,hl⟩ := strict_low a b distinct .neutral _ t (.call i _ _ _ eq) hlow
        cases t <;> simp_all [Low,Safe]
      | low e =>
        have hlow : Low (Store.low e) := trivial
        obtain ⟨ht,hl⟩ := strict_low a b distinct (.low e) _ t (.call i _ _ _ eq) hlow
        cases t <;> simp_all [Low,Safe]
      | mid e =>
        cases i with
        | select f => simp [finish,step] at eq; obtain ⟨rfl,rfl⟩:=eq; exact ⟨trivial,Or.inr ⟨_,rfl⟩⟩
        | read => simp [finish,step] at eq; obtain ⟨rfl,rfl⟩:=eq; exact ⟨hs,Or.inr ⟨_,rfl⟩⟩
        | vertex v =>
          by_cases hv : v=b e
          · subst v; simp [finish,step] at eq; obtain ⟨rfl,rfl⟩:=eq; exact ⟨hs,Or.inr ⟨_,rfl⟩⟩
          · by_cases ha : v=a e
            · subst v; simp [finish,step,distinct e] at eq; obtain ⟨rfl,rfl⟩:=eq; exact ⟨trivial,Or.inr ⟨_,rfl⟩⟩
            · simp [finish,step,hv,ha] at eq; obtain ⟨rfl,rfl⟩:=eq; exact ⟨hs,Or.inr ⟨_,rfl⟩⟩
      | high e => contradiction
  | stopFeedback v s t heq openPort =>
    refine ⟨?_,Or.inl rfl⟩
    cases s with
    | neutral => simp [step] at heq
    | low e =>
      by_cases hv : v=a e
      · subst v; simp [step] at heq; subst t; exact openPort
      · simp [step,hv] at heq
    | mid e =>
      by_cases hv : v=b e
      · subst v
        exact False.elim ((hc e).elim hs openPort)
      · by_cases ha : v=a e
        · subst v; simp [step,distinct e] at heq
        · simp [step,hv,ha] at heq
    | high e => contradiction

include distinct in
theorem ordinary_simulated (W : V → Prop) (hc : Cover a b W)
    (s r : Store E) (ls) (t) (hs : Safe a W s) (hr : Low r)
    (h : Trace (Ordinary a b W) s ls t) :
    ∃ u, Trace (Strict a b) r ls u := by
  induction h generalizing r with
  | nil s => exact ⟨r,.nil r⟩
  | cons h rest ih =>
    obtain ⟨hs',ha⟩ := ordinary_safe a b distinct W hc _ _ _ h hs
    obtain ⟨r',h',hr'⟩ := realize_allowed a b distinct r _ hr ha
    obtain ⟨u,hu⟩ := ih r' hs' hr'
    exact ⟨u,.cons h' hu⟩

include distinct in
theorem cover_sound (W : V → Prop) (hc : Cover a b W) : Sound a b W := by
  intro ls t h
  exact ordinary_simulated a b distinct W hc .neutral .neutral ls t (by trivial) (by trivial) h

include distinct in
theorem strict_trace_allowed (s : Store E) (ls t) (hs : Low s)
    (h : Trace (Strict a b) s ls t) : ∀ l ∈ ls, Allowed l := by
  induction h with
  | nil s => simp
  | cons h rest ih =>
    obtain ⟨ht,ha⟩ := strict_low a b distinct _ _ _ h hs
    intro l hl
    rcases List.mem_cons.mp hl with rfl|hm
    · exact ha
    · exact ih ht l hm

/-- A missed edge yields the explicit four-event witness, beginning with
selection, then one stopped feedback traversal per endpoint, then read. -/
def witness (e : E) : List (Loc V E × Loc V E) :=
  [(.inl (.select e),.inr false),
   (.inl (.vertex (a e)),.inl (.vertex (a e))),
   (.inl (.vertex (b e)),.inl (.vertex (b e))),
   (.inl .read,.inr true)]

include distinct in
theorem missed_edge_bad (W : V → Prop) (e : E) (ha : ¬ W (a e)) (hb : ¬ W (b e)) :
    ¬ Sound a b W := by
  intro sound
  have h : Trace (Ordinary a b W) .neutral (witness a b e) (.high e) := by
    exact .cons (.strict (.call (.select e) .neutral false (.low e) rfl))
      (.cons (.stopFeedback (a e) (.low e) (.mid e) (by simp [step]) ha)
        (.cons (.stopFeedback (b e) (.mid e) (.high e) (by simp [step]) hb)
          (.cons (.strict (.call .read (.high e) true (.high e) rfl)) (.nil _))))
  obtain ⟨u,hu⟩ := sound _ _ h
  have hn := strict_trace_allowed a b distinct .neutral _ _ (by trivial) hu
    (.inl Input.read,.inr true) (by simp [witness])
  simp [Allowed] at hn

include distinct in
/-- Fixed-neutral selective soundness is exactly vertex cover. -/
theorem sound_iff_cover (W : V → Prop) : Sound a b W ↔ Cover a b W := by
  constructor
  · intro hs e
    classical
    by_cases ha : W (a e)
    · exact Or.inl ha
    · by_cases hb : W (b e)
      · exact Or.inr hb
      · exact (missed_edge_bad a b distinct W e ha hb hs).elim
  · exact cover_sound a b distinct W

/-- The literal unwrapped local graph: an output has no outgoing edge.
    A positive path may pass a visible entrance without stopping. -/
def walk : Nat → Loc V E × Store E → Option (Loc V E × Store E)
  | 0, p => some p
  | _+1, (.inr _,_) => none
  | n+1, (.inl i,s) => walk n (step a b i s)

theorem one_visit (i : Input V E) (s : Store E) :
    walk a b 1 (.inl i,s) = some (step a b i s) := rfl

include distinct in
theorem feedback_is_vertex (i j : Input V E) (s t : Store E)
    (h : step a b i s = (.inl j,t)) :
    ∃ v, i = .vertex v ∧ j = i := by
  cases i with
  | select e => simp [step] at h
  | read => cases s <;> simp [step] at h
  | vertex v =>
    cases s with
    | neutral => simp [step] at h
    | low e =>
      by_cases hv : v = a e
      · subst v; simp [step] at h
        exact ⟨_,rfl,h.1.symm⟩
      · simp [step,hv] at h
    | mid e =>
      by_cases hv : v = b e
      · subst v; simp [step] at h
        exact ⟨_,rfl,h.1.symm⟩
      · by_cases ha : v = a e
        · subst v; simp [step,distinct e] at h
        · simp [step,hv,ha] at h
    | high e =>
      by_cases hv : v = b e <;> simp [step,hv] at h

include distinct in
theorem positive_routes (i : Input V E) (s : Store E) (n : Nat)
    (p : Loc V E × Store E) (h : walk a b (n+1) (.inl i,s) = some p) :
    (n=0 ∧ p=step a b i s) ∨
      (n=1 ∧ p=finish a b i s) := by
  cases n with
  | zero => exact Or.inl ⟨rfl,(Option.some.inj h).symm⟩
  | succ n =>
    cases hstep : step a b i s with
    | mk loc t =>
      cases loc with
      | inr o => simp [walk,hstep] at h
      | inl j =>
        have hf : finish a b i s = step a b j t := by simp [finish,hstep]
        obtain ⟨o,u,ho⟩ := finish_terminal a b distinct i s
        have hj : step a b j t = (.inr o,u) := hf.symm.trans ho
        cases n with
        | zero =>
          simp [walk,hstep,hj] at h
          exact Or.inr ⟨rfl,by rw [ho]; exact h.symm⟩
        | succ n => simp [walk,hstep,hj] at h

/-- A masked positive path: wrapper entrances add a fresh identity visit
    at the beginning, which leaves the core path unchanged; an original
    interior vertex inlet ceases to be a public endpoint when wrapped.
    This predicate records the nonempty original visit count only. -/
def PositiveBlock (W : V → Prop) (i : Input V E) (s : Store E)
    (p : Loc V E) (t : Store E) : Prop :=
  (∃ n, walk a b (n+1) (.inl i,s) = some (p,t)) ∧
    match p with | .inl (.vertex v) => ¬ W v | .inl _ => False | .inr _ => True

include distinct in
theorem block_iff (W : V → Prop) (s t : Store E) (l : Loc V E × Loc V E) :
    Ordinary a b W s l t ↔
      (l.1=l.2 ∧ s=t) ∨
        ∃ i, l.1=.inl i ∧ PositiveBlock a b W i s l.2 t := by
  constructor
  · intro h
    cases h with
    | strict h =>
      cases h with
      | idle => exact Or.inl ⟨rfl,rfl⟩
      | call i s o t eq =>
        refine Or.inr ⟨i,rfl,?_,trivial⟩
        cases hstep : step a b i s with
        | mk p u =>
          cases p with
          | inr r =>
            have he : finish a b i s = (.inr r,u) := by simp [finish,hstep]
            rw [eq] at he
            cases he
            exact ⟨0,by simp [walk,hstep]⟩
          | inl j =>
            have he : step a b j u = (.inr o,t) := by simpa [finish,hstep] using eq
            exact ⟨1,by simp [walk,hstep,he]⟩
    | stopFeedback v s t h openPort =>
      exact Or.inr ⟨.vertex v,rfl,⟨0,by simp [walk,h]⟩,openPort⟩
  · rintro (⟨hl,hs⟩ | ⟨i,hi,⟨n,walks⟩,visible⟩)
    · obtain ⟨x,y⟩ := l; change x=y at hl; subst y; subst t
      exact .strict (.idle x s)
    · obtain ⟨x,y⟩ := l; change x=.inl i at hi; subst x
      rcases positive_routes a b distinct i s n (y,t) walks with ⟨_,he⟩ | ⟨_,he⟩
      · cases y with
        | inr o =>
          have eq : finish a b i s = (.inr o,t) := by unfold finish; rw [← he]
          exact .strict (.call i s o t eq)
        | inl j =>
          obtain ⟨v,rfl,rfl⟩ := feedback_is_vertex a b distinct i j s t he.symm
          exact .stopFeedback v s t he.symm visible
      · obtain ⟨o,u,eq⟩ := finish_terminal a b distinct i s
        rw [eq] at he; cases he
        exact .strict (.call i s o t eq)

#print axioms block_iff
#print axioms finish_terminal
#print axioms sound_iff_cover
end PriorArt.SelectiveHardness
