import SelectiveResidual

/-! Directed label cut encoded by a single explicit table. Outgoing arcs
are indexed independently at each vertex; the successor cycles through
those indices. Parallel edges and loops are allowed. The target has no
outgoing edges (delete outgoing target edges before encoding). -/
namespace PriorArt.LabelCutNative

variable {V C : Type} [DecidableEq V] [DecidableEq C]

abbrev Edge (d : V → Nat) := (v : V) × Fin (d v)

inductive Store {V : Type} (d : V → Nat)
  | dead
  | ready (e : Edge d)
  | paused (e : Edge d)

abbrev Loc (C : Type) := C ⊕ Unit

structure Graph (V C : Type) where
  degree : V → Nat
  destination : Edge degree → V
  color : Edge degree → C
  control : C → C
  control_ne : ∀ p, control p ≠ p
  source : V
  target : V
  source_ne : source ≠ target
  target_zero : degree target = 0

variable (g : Graph V C)

def first (u : V) : Store g.degree :=
  if h : 0 < g.degree u then .ready ⟨u,⟨0,h⟩⟩ else .dead

def next (e : Edge g.degree) : Edge g.degree :=
  ⟨e.1, if h : e.2.val + 1 < g.degree e.1 then ⟨e.2.val+1,h⟩
     else ⟨0,Nat.zero_lt_of_lt e.2.isLt⟩⟩

def initial : Store g.degree := first g g.source

/-- The output tag is literally the destination, with fixed feedback wire
for every input label and one terminal tag. -/
def step (i : C) (s : Store g.degree) : Loc C × Store g.degree :=
  match s with
  | .dead => (.inr (),.dead)
  | .ready e =>
    let p := g.color e
    let c := g.control p
    if g.destination e = g.target then
      if i = c then (.inl p,.ready e)
      else if i = p then (.inr (),.ready (next g e))
      else (.inr (),.ready e)
    else
      if i = p then (.inl p,.paused e)
      else if i = c then (.inr (),.ready (next g e))
      else (.inr (),.ready e)
  | .paused e =>
    let p := g.color e
    let c := g.control p
    if i = p then (.inr (),.ready e)
    else if i = c then (.inr (),first g (g.destination e))
    else (.inr (),.paused e)

def finish (i : C) (s : Store g.degree) : Loc C × Store g.degree :=
  match step g i s with
  | (.inl j,t) => step g j t
  | (.inr o,t) => (.inr o,t)

omit [DecidableEq V] [DecidableEq C] in
theorem next_tail (e : Edge g.degree) : (next g e).1=e.1 := rfl

theorem finish_exit (i : C) (s : Store g.degree) :
    ∃ t, finish g i s = (.inr (),t) := by
  cases s with
  | dead => exact ⟨_,rfl⟩
  | paused e =>
    by_cases hp : i=g.color e
    · exact ⟨.ready e,by simp [finish,step,hp]⟩
    · by_cases hc : i=g.control (g.color e)
      · exact ⟨first g (g.destination e),by simp [finish,step,hc,g.control_ne _]⟩
      · exact ⟨.paused e,by simp [finish,step,hp,hc]⟩
  | ready e =>
    by_cases ht : g.destination e = g.target
    · by_cases hc : i=g.control (g.color e)
      · exact ⟨.ready (next g e),by simp [finish,step,ht,hc,Ne.symm (g.control_ne _)]⟩
      · by_cases hp : i=g.color e
        · subst i; exact ⟨.ready (next g e),by simp [finish,step,ht,Ne.symm (g.control_ne _)]⟩
        · exact ⟨.ready e,by simp [finish,step,ht,hc,hp]⟩
    · by_cases hp : i=g.color e
      · exact ⟨.ready e,by simp [finish,step,ht,hp]⟩
      · by_cases hc : i=g.control (g.color e)
        · subst i; exact ⟨.ready (next g e),by simp [finish,step,ht,g.control_ne _]⟩
        · exact ⟨.ready e,by simp [finish,step,ht,hp,hc]⟩

abbrev Letter (C : Type) := Loc C × Loc C

inductive Strict : Store g.degree → Letter C → Store g.degree → Prop
  | idle (q s) : Strict s (q,q) s
  | call (i s t) (h : finish g i s = (.inr (),t)) :
    Strict s (.inl i,.inr ()) t

inductive Ordinary (W : C → Prop) : Store g.degree → Letter C → Store g.degree → Prop
  | strict (h : Strict g s a t) : Ordinary W s a t
  | stop (i j s t) (h : step g i s = (.inl j,t)) (openPort : ¬ W j) :
    Ordinary W s (.inl i,.inl j) t

def Allowed (a : Letter C) : Prop := a.1=a.2 ∨ ∃ i, a = (.inl i,.inr ())

theorem strict_allowed {s t} {l : Letter C} (h : Strict g s l t) : Allowed l := by
  cases h
  · exact Or.inl rfl
  · exact Or.inr ⟨_,rfl⟩

theorem strict_exists (s : Store g.degree) (l : Letter C) (h : Allowed l) :
    ∃ t, Strict g s l t := by
  rcases h with he | ⟨i,rfl⟩
  · obtain ⟨p,q⟩:=l
    change p=q at he; subst q
    exact ⟨s,.idle _ _⟩
  · obtain ⟨t,h⟩ := finish_exit g i s
    exact ⟨t,.call i s t h⟩

theorem strict_words (s : Store g.degree) (ls : List (Letter C)) :
    SelectiveResidual.Legal (Strict g) s ls ↔ ∀ l ∈ ls, Allowed l := by
  induction ls generalizing s with
  | nil => simp [SelectiveResidual.Legal]
  | cons l ls ih =>
    constructor
    · rintro ⟨t,h,tail⟩ x hx
      rcases List.mem_cons.mp hx with rfl|hm
      · exact strict_allowed g h
      · exact (ih t).mp tail x hm
    · intro h
      obtain ⟨t,ht⟩ := strict_exists g s l (h l (by simp))
      exact ⟨t,ht,(ih t).mpr (fun x hx => h x (by simp [hx]))⟩

/-- Graph reachability after deleting all edges whose colour is protected. -/
inductive Reach (W : C → Prop) : V → Prop
  | root : Reach W g.source
  | edge (e : Edge g.degree) (h : Reach W e.1) (openPort : ¬ W (g.color e)) :
    Reach W (g.destination e)

def Cut (W : C → Prop) : Prop := ¬ Reach g W g.target

/-- Observable state reachability, using exactly the local table and
interrupted/complete observations. -/
inductive Reached (W : C → Prop) : Store g.degree → Prop
  | root : Reached W (initial g)
  | step (hs : Reached W s) (h : Ordinary g W s l t) : Reached W t

def Good (W : C → Prop) : Store g.degree → Prop
  | .dead => True
  | .ready e => Reach g W e.1
  | .paused e => Reach g W e.1 ∧ ¬ W (g.color e) ∧ g.destination e ≠ g.target

omit [DecidableEq V] [DecidableEq C] in
theorem first_good (W : C → Prop) (u : V) (h : Reach g W u) :
    Good g W (first g u) := by
  unfold first
  split
  · exact h
  · trivial

omit [DecidableEq V] [DecidableEq C] in
theorem no_target_tail (e : Edge g.degree) : e.1 ≠ g.target := by
  intro h
  have h2:=e.2.isLt
  have hd : g.degree e.1 = 0 := (congrArg g.degree h).trans g.target_zero
  omega

omit [DecidableEq V] [DecidableEq C] in
theorem initial_good (W : C → Prop) : Good g W (initial g) :=
  first_good g W _ .root

theorem strict_good (W : C → Prop) {s t : Store g.degree} {l : Letter C}
    (hs : Good g W s) (h : Strict g s l t) : Good g W t := by
  cases h with
  | idle => exact hs
  | call i s t eq =>
    cases s with
    | dead => simp [finish,step] at eq; subst t; trivial
    | ready e =>
      by_cases hd : g.destination e=g.target
      · by_cases hc : i=g.control (g.color e)
        · simp [finish,step,hd,hc,Ne.symm (g.control_ne _)] at eq
          subst t; exact hs
        · by_cases hp : i=g.color e
          · subst i
            simp [finish,step,hd,Ne.symm (g.control_ne _)] at eq
            subst t; exact hs
          · simp [finish,step,hd,hc,hp] at eq
            subst t; exact hs
      · by_cases hp : i=g.color e
        · simp [finish,step,hd,hp] at eq
          subst t; exact hs
        · by_cases hc : i=g.control (g.color e)
          · subst i
            simp [finish,step,hd,g.control_ne _] at eq
            subst t; exact hs
          · simp [finish,step,hd,hp,hc] at eq
            subst t; exact hs
    | paused e =>
      by_cases hp : i=g.color e
      · simp [finish,step,hp] at eq
        subst t; exact hs.1
      · by_cases hc : i=g.control (g.color e)
        · subst i
          simp [finish,step,g.control_ne _] at eq
          subst t
          exact first_good g W _ (.edge e hs.1 hs.2.1)
        · simp [finish,step,hp,hc] at eq
          subst t; exact hs

theorem ordinary_good (W : C → Prop) (cut : Cut g W)
    {s t : Store g.degree} {l : Letter C} (hs : Good g W s) (h : Ordinary g W s l t) :
    Good g W t ∧ Allowed l := by
  cases h with
  | strict h => exact ⟨strict_good g W hs h,strict_allowed g h⟩
  | stop i j s t h openPort =>
    cases s with
    | dead => simp [step] at h
    | paused e =>
      by_cases hp : i=g.color e
      · simp [step,hp] at h
      · by_cases hc : i=g.control (g.color e)
        · subst i; simp [step,g.control_ne _] at h
        · simp [step,hp,hc] at h
    | ready e =>
      by_cases hd : g.destination e=g.target
      · by_cases hc : i=g.control (g.color e)
        · simp [step,hd,hc] at h
          obtain ⟨rfl,rfl⟩ := h
          exact False.elim (cut (hd ▸ Reach.edge e hs openPort))
        · by_cases hp : i=g.color e
          · subst i; simp [step,hd,Ne.symm (g.control_ne _)] at h
          · simp [step,hd,hc,hp] at h
      · by_cases hp : i=g.color e
        · simp [step,hd,hp] at h
          obtain ⟨rfl,rfl⟩ := h
          subst i
          exact ⟨⟨hs,openPort,hd⟩,Or.inl rfl⟩
        · by_cases hc : i=g.control (g.color e)
          · subst i; simp [step,hd,g.control_ne _] at h
          · simp [step,hd,hp,hc] at h

theorem good_word (W : C → Prop) (cut : Cut g W) (s : Store g.degree)
    (hgood : Good g W s) (ls : List (Letter C))
    (h : SelectiveResidual.Legal (Ordinary g W) s ls) :
    ∀ l ∈ ls, Allowed l := by
  induction ls generalizing s with
  | nil => simp
  | cons a ls ih =>
    obtain ⟨t,step,tail⟩ := h
    obtain ⟨ht,ha⟩ := ordinary_good g W cut hgood step
    intro l hl
    rcases List.mem_cons.mp hl with rfl|hm
    · exact ha
    · exact ih t ht tail l hm

def Sound (W : C → Prop) : Prop := ∀ ls,
    SelectiveResidual.Legal (Ordinary g W) (initial g) ls ↔
      SelectiveResidual.Legal (Strict g) (initial g) ls

theorem cut_sound (W : C → Prop) (cut : Cut g W) : Sound g W := by
  intro ls
  constructor
  · intro h
    exact (strict_words g _ ls).mpr (good_word g W cut _ (initial_good g W) _ h)
  · exact SelectiveResidual.legal_mono (fun _ _ _ h => .strict h) _ _

/-- The actual completed call that advances the cyclic local enumeration. -/
theorem ready_next (W : C → Prop) (e : Edge g.degree)
    (h : Reached g W (.ready e)) : Reached g W (.ready (next g e)) := by
  by_cases hd : g.destination e=g.target
  · exact .step h (.strict (.call (g.color e) _ _
        (by simp [finish,step,hd,Ne.symm (g.control_ne _)])))
  · exact .step h (.strict (.call (g.control (g.color e)) _ _
        (by simp [finish,step,hd,g.control_ne _])))

/-- Starting at the first index, every outgoing edge is reached by cycling
locally. No selection oracle or assumed reachability of a schedule. -/
theorem every_ready (W : C → Prop) (u : V) (h : Reached g W (first g u))
    (k : Nat) (hk : k < g.degree u) : Reached g W (.ready ⟨u,⟨k,hk⟩⟩) := by
  induction k with
  | zero =>
    have hn : 0 < g.degree u := hk
    simpa [first,hn] using h
  | succ k ih =>
    have h' : k < g.degree u := by omega
    have p := ready_next g W ⟨u,⟨k,h'⟩⟩ (ih h')
    simpa [next,hk] using p

theorem reached_pause (W : C → Prop) (e : Edge g.degree) (hd : g.destination e ≠ g.target)
    (hp : ¬ W (g.color e)) (h : Reached g W (.ready e)) : Reached g W (.paused e) :=
  .step h (.stop (g.color e) (g.color e) _ _ (by simp [step,hd]) hp)

theorem paused_to_destination (W : C → Prop) (e : Edge g.degree)
    (h : Reached g W (.paused e)) : Reached g W (first g (g.destination e)) :=
  .step h (.strict (.call (g.control (g.color e)) _ _ (by simp [finish,step,g.control_ne _])))

theorem graph_reaches_first (W : C → Prop) (u : V)
    (h : Reach g W u) (hn : u≠g.target) : Reached g W (first g u) := by
  induction h with
  | root => exact .root
  | edge e h hp ih =>
    have ht := ih (no_target_tail g e)
    have he : Reached g W (.ready e) := by
      rcases e with ⟨v,k⟩
      exact every_ready g W v ht k.val k.isLt
    exact paused_to_destination g W e (reached_pause g W e hn hp he)

/-- Add a reachable prefix to any legal suffix. The prefix may be chosen
nondeterministically, but the appended word is an actual execution. -/
theorem prefix_suffix (W : C → Prop) (s : Store g.degree)
    (h : Reached g W s) (ls : List (Letter C))
    (legal : SelectiveResidual.Legal (Ordinary g W) s ls) :
    ∃ pre, SelectiveResidual.Legal (Ordinary g W) (initial g) (pre++ls) := by
  induction h generalizing ls with
  | root => exact ⟨[],legal⟩
  | @step s l t h tr ih =>
    obtain ⟨pre,hp⟩ := ih (l::ls) ⟨t,tr,legal⟩
    exact ⟨pre++[l],by simpa [List.append_assoc] using hp⟩

omit [DecidableEq V] [DecidableEq C] in
theorem last_edge (W : C → Prop) (u : V) (h : Reach g W u)
    (ht : u=g.target) : ∃ e : Edge g.degree,
      Reach g W e.1 ∧ ¬ W (g.color e) ∧ g.destination e=g.target := by
  cases h with
  | root => exact False.elim (g.source_ne ht)
  | edge e he hp => exact ⟨e,he,hp,ht⟩

theorem graph_path_bad (W : C → Prop) (h : Reach g W g.target) : ¬ Sound g W := by
  intro sound
  obtain ⟨e,he,hp,hd⟩ := last_edge g W _ h rfl
  have hfirst := graph_reaches_first g W e.1 he (no_target_tail g e)
  have hready : Reached g W (.ready e) := by
    rcases e with ⟨v,k⟩
    exact every_ready g W v hfirst k.val k.isLt
  let l : Letter C := (.inl (g.control (g.color e)),.inl (g.color e))
  have stop : Ordinary g W (.ready e) l (.ready e) :=
    .stop (g.control (g.color e)) (g.color e) _ _ (by simp [step,hd]) hp
  obtain ⟨pre,hp⟩ := prefix_suffix g W _ hready [l] ⟨_,stop,trivial⟩
  have legal := (sound (pre++[l])).mp hp
  have allow := (strict_words g _ _).mp legal l (by simp)
  rcases allow with eq|⟨i,eq⟩
  · exact g.control_ne _ (Sum.inl.inj eq)
  · have ht := congrArg Prod.snd eq; simp [l] at ht

theorem sound_iff_cut (W : C → Prop) : Sound g W ↔ Cut g W := by
  constructor
  · intro h path
    exact graph_path_bad g W path h
  · exact cut_sound g W

/-- Every positive run is either one visit or a feedback plus the
second visit. No implicit stop, timeout, or third step is assumed. -/
def walk : Nat → Loc C × Store g.degree → Option (Loc C × Store g.degree)
  | 0,p => some p
  | _+1,(.inr _,_) => none
  | n+1,(.inl i,s) => walk n (step g i s)

theorem positive_routes (i : C) (s : Store g.degree) (n : Nat)
    (p : Loc C × Store g.degree) (h : walk g (n+1) (.inl i,s) = some p) :
    (n=0 ∧ p=step g i s) ∨
      (n=1 ∧ p=finish g i s) := by
  cases n with
  | zero => exact Or.inl ⟨rfl,(Option.some.inj h).symm⟩
  | succ n =>
    cases hstep : step g i s with
    | mk loc t =>
      cases loc with
      | inr o => simp [walk,hstep] at h
      | inl j =>
        have hf : finish g i s = step g j t := by simp [finish,hstep]
        obtain ⟨u,ho⟩ := finish_exit g i s
        have hj : step g j t = (.inr (),u) := hf.symm.trans ho
        cases n with
        | zero =>
          simp [walk,hstep,hj] at h
          exact Or.inr ⟨rfl,by rw [ho]; exact h.symm⟩
        | succ n => simp [walk,hstep,hj] at h

theorem completes_in_two (i : C) (s : Store g.degree) :
    ∃ n t, 0<n ∧ n≤2 ∧ walk g n (.inl i,s)=some (.inr (),t) := by
  cases hs : step g i s with
  | mk p t =>
    cases p with
    | inr o => cases o; exact ⟨1,t,by decide,by decide,by simp [walk,hs]⟩
    | inl j =>
      obtain ⟨u,hu⟩:=finish_exit g i s
      have he : step g j t = (.inr (),u) := by simpa [finish,hs] using hu
      exact ⟨2,u,by decide,by decide,by simp [walk,hs,he]⟩

def UniformSound (W : C → Prop) : Prop := ∀ s ls,
  SelectiveResidual.Legal (Ordinary g W) s ls ↔ SelectiveResidual.Legal (Strict g) s ls

def TargetCovered (W : C → Prop) : Prop :=
  ∀ e : Edge g.degree, g.destination e = g.target → W (g.color e)

theorem ordinary_allowed_uniform (W : C → Prop) (hc : TargetCovered g W)
    {s t : Store g.degree} {l : Letter C} (h : Ordinary g W s l t) : Allowed l := by
  cases h with
  | strict h => exact strict_allowed g h
  | stop i j s t h openPort =>
    cases s with
    | dead => simp [step] at h
    | paused e =>
      by_cases hp : i=g.color e
      · simp [step,hp] at h
      · by_cases hctrl : i=g.control (g.color e)
        · subst i; simp [step,g.control_ne _] at h
        · simp [step,hp,hctrl] at h
    | ready e =>
      by_cases hd : g.destination e=g.target
      · by_cases hctrl : i=g.control (g.color e)
        · simp [step,hd,hctrl] at h
          obtain ⟨rfl,rfl⟩ := h
          exact False.elim (openPort (hc e hd))
        · by_cases hp : i=g.color e
          · subst i; simp [step,hd,Ne.symm (g.control_ne _)] at h
          · simp [step,hd,hctrl,hp] at h
      · by_cases hp : i=g.color e
        · simp [step,hd,hp] at h
          obtain ⟨rfl,rfl⟩ := h
          subst i
          exact Or.inl rfl
        · by_cases hctrl : i=g.control (g.color e)
          · subst i; simp [step,hd,g.control_ne _] at h
          · simp [step,hd,hp,hctrl] at h

theorem uniform_word (W : C → Prop) (hc : TargetCovered g W) (s : Store g.degree)
    (ls : List (Letter C)) (h : SelectiveResidual.Legal (Ordinary g W) s ls) :
    ∀ l ∈ ls, Allowed l := by
  induction ls generalizing s with
  | nil => simp
  | cons a ls ih =>
    obtain ⟨t,step,tail⟩ := h
    intro l hl
    rcases List.mem_cons.mp hl with rfl|hm
    · exact ordinary_allowed_uniform g W hc step
    · exact ih t tail l hm

theorem uniform_iff_target_colors (W : C → Prop) : UniformSound g W ↔ TargetCovered g W := by
  constructor
  · intro h e he
    classical
    apply Classical.byContradiction; intro hn
    let l : Letter C := (.inl (g.control (g.color e)),.inl (g.color e))
    have stop : Ordinary g W (.ready e) l (.ready e) :=
      .stop (g.control (g.color e)) (g.color e) _ _ (by simp [step,he]) hn
    have legal : SelectiveResidual.Legal (Ordinary g W) (.ready e) [l] := ⟨_,stop,trivial⟩
    have allow := (strict_words g _ _).mp ((h (.ready e) [l]).mp legal) l (by simp)
    rcases allow with eq|⟨i,eq⟩
    · exact g.control_ne _ (Sum.inl.inj eq)
    · have ht := congrArg Prod.snd eq; simp [l] at ht
  · intro hc s ls
    constructor
    · intro h
      exact (strict_words g _ _).mpr (uniform_word g W hc s ls h)
    · exact SelectiveResidual.legal_mono (fun _ _ _ h => .strict h) _ _

#print axioms uniform_iff_target_colors
#print axioms sound_iff_cut
#print axioms strict_words
#print axioms completes_in_two
end PriorArt.LabelCutNative
