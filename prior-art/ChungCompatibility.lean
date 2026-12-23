import DirectedQuotient

/-!
# Compatibility with ordinary traversal-language contraction

We retain origin tags (physical visits and inert original-port
stutters). A physical visit can map to a same-class traversal and
must never be mistaken for an inserted inert self-loop.
-/
namespace PriorArt.ChungCompatibility
open IOLanguage Network LanguageTensor DirectedQuotient

abbrev Arc (C : Type) := C × C

/-- Contiguous composable path of raw events; projection gives each
    event's directed endpoints. The empty path is at one class. -/
inductive Path (f : R → Arc C) : C → List R → C → Prop where
  | nil (a : C) : Path f a [] a
  | cons (x : R) (tail : Path f (f x).2 xs b) :
      Path f (f x).1 (x::xs) b

theorem Path.append {f : R → Arc C} {a b c : C} {xs ys : List R}
    (p : Path f a xs b) (q : Path f b ys c) : Path f a (xs++ys) c := by
  induction p with
  | nil a => exact q
  | cons x tail ih => exact .cons x (ih q)

/-- Chung Def. 3.12's adjacent transitive contraction, at the level of
    ordinary location-pair sequences. -/
inductive Fold : List (Arc C) → List (Arc C) → Prop where
  | one (pre post : List (Arc C)) (a b c : C) :
      Fold (pre++[(a,b),(b,c)]++post) (pre++[(a,c)]++post)

/-- Reflexive-transitive closure of adjacent folds. -/
inductive Contracts : List (Arc C) → List (Arc C) → Prop where
  | refl (xs : List (Arc C)) : Contracts xs xs
  | more (prior : Contracts xs ys) (one : Fold ys zs) : Contracts xs zs

theorem Contracts.trans {xs ys zs : List (Arc C)}
    (h : Contracts xs ys) (g : Contracts ys zs) : Contracts xs zs := by
  induction g with
  | refl => exact h
  | more prior one ih => exact .more ih one

theorem Fold.prepend (pre : List (Arc C)) {xs ys : List (Arc C)}
    (h : Fold xs ys) : Fold (pre++xs) (pre++ys) := by
  cases h with
  | one p s a b c => simpa [List.append_assoc] using Fold.one (pre++p) s a b c

theorem Fold.append (post : List (Arc C)) {xs ys : List (Arc C)}
    (h : Fold xs ys) : Fold (xs++post) (ys++post) := by
  cases h with
  | one p s a b c => simpa [List.append_assoc] using Fold.one p (s++post) a b c

theorem Contracts.prepend (pre : List (Arc C)) {xs ys : List (Arc C)}
    (h : Contracts xs ys) : Contracts (pre++xs) (pre++ys) := by
  induction h with
  | refl => exact .refl _
  | more p f ih => exact .more ih (f.prepend pre)

theorem Contracts.append (post : List (Arc C)) {xs ys : List (Arc C)}
    (h : Contracts xs ys) : Contracts (xs++post) (ys++post) := by
  induction h with
  | refl => exact .refl _
  | more p f ih => exact .more ih (f.append post)

theorem Path.nil_end {f : R → Arc C} {a b : C} (h : Path f a [] b) : a=b := by
  cases h; rfl

/-- Every nonempty composable raw block contracts to its two endpoints. -/
theorem path_compact {f : R → Arc C} {a b : C} {xs : List R}
    (h : Path f a xs b) (ne : xs ≠ []) :
    Contracts (xs.map f) [(a,b)] := by
  induction h with
  | nil a => contradiction
  | cons x tail ih =>
    rename_i xs b
    by_cases empty : xs = []
    · subst xs
      have eq := tail.nil_end
      rw [← eq]
      exact .refl _
    · have rest := ih empty
      have pre := rest.prepend [f x]
      have fold : Fold ([f x]++[((f x).2,b)]) [((f x).1,b)] := by
        rcases e : f x with ⟨u,v⟩
        exact Fold.one [] [] u v b
      exact .more pre fold

/-- Partition the original raw events into consecutive nonempty,
    composable blocks with named projected endpoints. No raw event
    disappears simply because its projected endpoints coincide. -/
inductive Groups (f : R → Arc C) : List R → List (Arc C) → Prop where
  | nil : Groups f [] []
  | cons (path : Path f a block b) (ne : block ≠ [])
      (rest : Groups f tail ys) :
      Groups f (block++tail) ((a,b)::ys)

theorem groups_refl (f : R → Arc C) (xs : List R) :
    Groups f xs (xs.map f) := by
  induction xs with
  | nil => exact .nil
  | cons x xs ih => exact .cons (.cons x (.nil (f x).2)) (by simp) ih

/-- One transitive fold after grouping concatenates two adjacent blocks. -/
theorem groups_fold_at (f : R → Arc C) (pre post : List (Arc C))
    (a b c : C) (raw : List R)
    (h : Groups f raw (pre++[(a,b),(b,c)]++post)) :
    Groups f raw (pre++[(a,c)]++post) := by
  induction pre generalizing raw with
  | nil =>
    cases h with
    | cons p np tail =>
      cases tail with
      | cons q nq rest =>
        simpa [List.append_assoc] using Groups.cons (p.append q) (by simp [np]) rest
  | cons head pre ih =>
    cases h with
    | cons p np tail =>
      exact .cons p np (ih _ tail)

theorem groups_of_contracts (f : R → Arc C) (raw : List R)
    (ys : List (Arc C)) (h : Contracts (raw.map f) ys) : Groups f raw ys := by
  induction h with
  | refl => exact groups_refl f raw
  | more prior step ih =>
    cases step with
    | one p s a b c => exact groups_fold_at f p s a b c raw ih

theorem contracts_of_groups (f : R → Arc C) (raw : List R)
    (ys : List (Arc C)) (h : Groups f raw ys) : Contracts (raw.map f) ys := by
  induction h with
  | nil => exact .refl _
  | cons path ne rest ih =>
    have first := path_compact path ne
    rw [List.map_append]
    exact (first.append _).trans (ih.prepend _)

theorem contraction_blocks (f : R → Arc C) (raw : List R)
    (ys : List (Arc C)) :
    Contracts (raw.map f) ys ↔ Groups f raw ys :=
  ⟨groups_of_contracts f raw ys,contracts_of_groups f raw ys⟩

/-! ## Tagged local visits and inert original-location self-loops -/

inductive Raw (Site I O : Type) where
  | visit (v : Visit Site I O)
  | stutter (p : Port Site I O)

def Raw.arc : Raw Site I O → Arc (Port Site I O)
  | .visit v => ((v.site,.inl v.input),(v.site,.inr v.output))
  | .stutter p => (p,p)

def erase : List (Raw Site I O) → List (Visit Site I O)
  | [] => []
  | .visit v::xs => v::erase xs
  | .stutter _::xs => erase xs

theorem erase_append (xs ys : List (Raw Site I O)) :
    erase (xs++ys) = erase xs ++ erase ys := by
  induction xs with
  | nil => rfl
  | cons x xs ih => cases x <;> simp [erase,ih]

theorem erase_visits (xs : List (Visit Site I O)) :
    erase (xs.map Raw.visit) = xs := by
  induction xs with
  | nil => rfl
  | cons x xs ih => simp [erase,ih]

def classArc (q : Admissible Site I O E C) (x : Raw Site I O) : Arc C :=
  (q.classes.ofPort x.arc.1,q.classes.ofPort x.arc.2)

/-- A genuine inert stutter has equal original port endpoints.
    Any real event retains its identity even if the class map identifies
    its endpoints, as in a self-feedback connection class. -/
theorem path_to_route (q : Admissible Site I O E C) (a b : C)
    (xs : List (Raw Site I O)) (p : Path (classArc q) a xs b)
    (out : E) (stop : q.destination b = .exit out) :
    ClassRoute q a (erase xs) out := by
  induction p with
  | nil a => exact .done a out stop
  | cons x tail ih =>
    cases x with
    | stutter p => exact ih stop
    | visit v => exact .more _ v.site v.input v.output rfl (ih stop)

/-- Public output class chosen for each external label. This extra
    observation condition prohibits aliases of distinct terminal
    classes. An exposed input class is necessarily disjoint from
    exposed terminal classes. -/
structure PublicExits (q : Admissible Site I O E C) where
  location : E → C
  terminal : ∀ out, q.destination (location out) = .exit out
  exactClass : ∀ c out, q.destination c = .exit out → c = location out

theorem public_input_output_disjoint (q : Admissible Site I O E C)
    (exits : PublicExits q) (i : Site) (p : I) (out : E) :
    q.classes.inlet i p ≠ exits.location out :=
  q.terminal_no_inlet _ _ (exits.terminal out) i p

/-- Given a directed path terminating at a declared external label,
    the sequence of actual primitive visits is an ordinary composable
    path between exactly the corresponding quotient classes. -/
theorem route_to_path (q : Admissible Site I O E C) (exits : PublicExits q)
    (a : C) (xs : List (Visit Site I O)) (out : E)
    (route : ClassRoute q a xs out) :
    Path (classArc q) a (xs.map Raw.visit) (exits.location out) := by
  induction route with
  | done k out stop =>
    have e := exits.exactClass k out stop
    subst k
    exact .nil _
  | more k i p o h tail ih =>
    subst k
    exact Path.cons (f := classArc q) (Raw.visit ⟨i,p,o⟩) ih

def externalArc (q : Admissible Site I O E C) (entry : J → Site × I)
    (exits : PublicExits q) (e : Event J E) : Arc C :=
  (q.classes.inlet (entry e.1).1 (entry e.1).2,exits.location e.2)

/-- Grouped ordinary projected paths restrict to strict external
    directed transactions, erasing only inserted inert raw events. -/
theorem groups_to_expands (q : Admissible Site I O E C)
    (entry : J → Site × I) (exits : PublicExits q)
    (h : History J E) (xs : List (Raw Site I O))
    (g : Groups (classArc q) xs (h.map (externalArc q entry exits))) :
    ClassExpands q entry h (erase xs) := by
  induction h generalizing xs with
  | nil =>
    cases g
    exact .nil
  | cons ev rest ih =>
    rcases ev with ⟨i,o⟩
    cases g with
    | cons path ne tail =>
      have route := path_to_route q _ _ _ path o (exits.terminal o)
      rw [erase_append]
      exact .cons i o route (ih _ tail)

/-- Conversely the original visits alone witness ordinary contraction
    for every complete directed public block. Nonempty follows from
    disjoint inlet and terminal classes, not from arbitrary padding. -/
theorem expands_to_groups (q : Admissible Site I O E C)
    (entry : J → Site × I) (exits : PublicExits q)
    (h : History J E) (xs : List (Visit Site I O))
    (r : ClassExpands q entry h xs) :
    Groups (classArc q) (xs.map Raw.visit) (h.map (externalArc q entry exits)) := by
  induction r with
  | nil => exact .nil
  | cons i o route rest ih =>
    rename_i segment hist tail
    have path := route_to_path q exits _ _ _ route
    have ne : segment.map (Raw.visit (Site := Site) (I := I) (O := O)) ≠ [] := by
      intro empty
      rw [empty] at path
      exact (public_input_output_disjoint q exits (entry i).1 (entry i).2 o)
        path.nil_end
    rw [List.map_append]
    exact .cons path ne ih

/-- Purely projected class-contraction formula, retaining origin tags
    in the tensor input. This is the ordinary adjacent contraction
    (equivalently contiguous block partition) on projected raw events. -/
def contracted [DecidableEq Site] (q : Admissible Site I O E C)
    (entry : J → Site × I) (exits : PublicExits q)
    (l : Site → Language I O) (h : History J E) : Prop :=
  ∃ raw : List (Raw Site I O), tensor l (erase raw) ∧
    Contracts (raw.map (classArc q)) (h.map (externalArc q entry exits))

theorem contracted_iff [DecidableEq Site] (q : Admissible Site I O E C)
    (entry : J → Site × I) (exits : PublicExits q)
    (l : Site → Language I O) (h : History J E) :
    contracted q entry exits l h ↔ classPublic q entry l h := by
  constructor
  · rintro ⟨raw,legal,contract⟩
    have groups := (contraction_blocks (classArc q) raw _).mp contract
    exact ⟨erase raw,groups_to_expands q entry exits h raw groups,legal⟩
  · rintro ⟨xs,expand,legal⟩
    have groups := expands_to_groups q entry exits h xs expand
    exact ⟨xs.map Raw.visit,by simpa [erase_visits] using legal,
      (contraction_blocks (classArc q) _ _).mpr groups⟩

theorem projected_execution_iff [DecidableEq Site] (q : Admissible Site I O E C)
    (entry : J → Site × I) (exits : PublicExits q)
    (components : Site → Component S I O)
    (s : Site → S) (h : History J E) :
    accepts (DirectedWiring.hidden ⟨components,q.wire⟩ entry) s h ↔
      contracted q entry exits (fun j => behavior (components j) (s j)) h :=
  (class_execution_iff q components entry s h).trans
    (contracted_iff q entry exits _ h).symm

/-! ## Local embedding into ordinary gizmo languages -/

abbrev LocalRaw (I O : Type) := (I × O) ⊕ (I ⊕ O)

def localArc : LocalRaw I O → Arc (I ⊕ O)
  | .inl (i,o) => (.inl i,.inr o)
  | .inr p => (p,p)

def localErase : List (LocalRaw I O) → History I O
  | [] => []
  | .inl ev::xs => ev::localErase xs
  | .inr _::xs => localErase xs

theorem localErase_append (xs ys : List (LocalRaw I O)) :
    localErase (xs++ys) = localErase xs ++ localErase ys := by
  induction xs with
  | nil => rfl
  | cons x xs ih => cases x <;> simp [localErase,ih]

/-- Embed the original strict language, allowing no new state-changing
    events: the extra events are exactly inert original-location loops. -/
def embedded (l : Language I O) (h : List (Arc (I ⊕ O))) : Prop :=
  ∃ raw, l.legal (localErase raw) ∧ raw.map localArc = h

theorem map_split {A B : Type} (f : A → B) (xs : List A) (a b : List B)
    (eq : xs.map f = a++b) :
    ∃ pre post, xs = pre++post ∧ pre.map f = a ∧ post.map f = b := by
  induction a generalizing xs with
  | nil => exact ⟨[],xs,rfl,rfl,eq⟩
  | cons head a ih =>
    cases xs with
    | nil => simp at eq
    | cons x xs =>
      obtain ⟨hx,tail⟩ := List.cons.inj eq
      obtain ⟨pre,post,h,e1,e2⟩ := ih xs tail
      exact ⟨x::pre,post,by simp [h],by simp [hx,e1],e2⟩

theorem embedded_selfloop (l : Language I O)
    (pre post : List (Arc (I ⊕ O))) (p : I ⊕ O)
    (h : embedded l (pre++post)) :
    embedded l (pre++[(p,p)]++post) := by
  obtain ⟨raw,legal,eq⟩ := h
  obtain ⟨x,y,e,ex,ey⟩ := map_split localArc raw pre post eq
  subst raw
  refine ⟨x++[.inr p]++y,?_,?_⟩
  · simpa [localErase_append,localErase] using legal
  · simp [localArc,ex,ey]

/-- Locally two genuine visits cannot be joined directly, since an
    output tag is disjoint from every input tag. Thus a composable
    adjacent pair has an inert stutter; contracting it preserves the
    entire local strict history. This argument does not apply AFTER
    quotienting the class labels. -/
theorem local_fold_pair (x y : LocalRaw I O)
    (h : (localArc x).2 = (localArc y).1) :
    ∃ z : LocalRaw I O, localArc z = ((localArc x).1,(localArc y).2) ∧
      localErase [x,y] = localErase [z] := by
  rcases x with ev|p
  · rcases ev with ⟨i,o⟩
    rcases y with ev'|q
    · rcases ev' with ⟨i',o'⟩
      cases h
    · exact ⟨.inl (i,o),by simp only [localArc] at h ⊢; rw [h],rfl⟩
  · rcases y with ev|q
    · rcases ev with ⟨i,o⟩
      exact ⟨.inl (i,o),by simp only [localArc] at h ⊢; rw [h],rfl⟩
    · exact ⟨.inr p,by simp only [localArc] at h ⊢; rw [h],rfl⟩

theorem embedded_fold (l : Language I O)
    (pre post : List (Arc (I ⊕ O))) (a b c : I ⊕ O)
    (h : embedded l (pre++[(a,b),(b,c)]++post)) :
    embedded l (pre++[(a,c)]++post) := by
  obtain ⟨raw,legal,eq⟩ := h
  have eq' : raw.map localArc = pre++([(a,b),(b,c)]++post) := by
    simpa [List.append_assoc] using eq
  obtain ⟨before,rest,e,eBefore,eRest⟩ :=
    map_split localArc raw pre ([(a,b),(b,c)]++post) eq'
  subst raw
  cases rest with
  | nil => simp at eRest
  | cons x rest =>
    cases rest with
    | nil => simp at eRest
    | cons y after =>
      obtain ⟨ex,et⟩ := List.cons.inj eRest
      obtain ⟨ey,eAfter⟩ := List.cons.inj et
      have matchAt : (localArc x).2 = (localArc y).1 := by rw [ex,ey]
      obtain ⟨z,ez,preserve⟩ := local_fold_pair x y matchAt
      refine ⟨before++[z]++after,?_,?_⟩
      · have changeLegal : localErase (before++(x::y::after)) =
            localErase (before++[z]++after) := by
          change localErase (before++([x,y]++after)) = _
          simp only [localErase_append,preserve]
          simp [List.append_assoc]
        rwa [← changeLegal]
      · simp [eBefore,eAfter,ez,ex,ey]

/-- Def. 3.6's two closure properties hold for the embedded local
    language as a genuine ordinary location-pair language. -/
theorem embedded_is_gizmo (l : Language I O) :
    (∀ pre post p, embedded l (pre++post) → embedded l (pre++[(p,p)]++post)) ∧
    (∀ pre post a b c, embedded l (pre++[(a,b),(b,c)]++post) →
      embedded l (pre++[(a,c)]++post)) :=
  ⟨embedded_selfloop l,embedded_fold l⟩

/-! ## The ordinary tensor on original, unquotiented locations -/

def Raw.site : Raw Site I O → Site
  | .visit v => v.site
  | .stutter p => p.1

def Raw.localEvent : Raw Site I O → LocalRaw I O
  | .visit v => .inl (v.input,v.output)
  | .stutter p => .inr p.2

def liftLocal (i : Site) : LocalRaw I O → Raw Site I O
  | .inl (p,o) => .visit ⟨i,p,o⟩
  | .inr p => .stutter (i,p)

theorem localArc_injective (x y : LocalRaw I O) (e : localArc x = localArc y) :
    x = y := by
  rcases x with ⟨i,o⟩|p <;> rcases y with ⟨j,r⟩|q
  · obtain ⟨e1,e2⟩ := Prod.mk.inj e
    cases e1
    cases e2
    rfl
  · obtain ⟨e1,e2⟩ := Prod.mk.inj e
    have impossible := e1.trans e2.symm
    cases impossible
  · obtain ⟨e1,e2⟩ := Prod.mk.inj e
    have impossible := e1.symm.trans e2
    cases impossible
  · obtain ⟨e1,e2⟩ := Prod.mk.inj e
    cases e1
    rfl

theorem list_localArc_injective (xs ys : List (LocalRaw I O))
    (eq : xs.map localArc = ys.map localArc) : xs=ys := by
  induction xs generalizing ys with
  | nil => cases ys <;> simp_all
  | cons x xs ih =>
    cases ys with
    | nil => simp at eq
    | cons y ys =>
      obtain ⟨he,te⟩ := List.cons.inj eq
      rw [localArc_injective x y he,ih ys te]

def originalProject [DecidableEq Site] (site : Site) :
    List (Arc (Port Site I O)) → List (Arc (I ⊕ O))
  | [] => []
  | a::xs => if a.1.1 = site then (a.1.2,a.2.2)::originalProject site xs
      else originalProject site xs

def rawProject [DecidableEq Site] (site : Site) :
    List (Raw Site I O) → List (LocalRaw I O)
  | [] => []
  | x::xs => if x.site = site then x.localEvent::rawProject site xs
      else rawProject site xs

theorem project_arc [DecidableEq Site] (site : Site) (xs : List (Raw Site I O)) :
    originalProject site (xs.map Raw.arc) = (rawProject site xs).map localArc := by
  induction xs with
  | nil => rfl
  | cons x xs ih =>
    cases x with
    | visit v =>
      by_cases e : v.site=site <;>
        simp [originalProject,rawProject,Raw.arc,Raw.site,Raw.localEvent,localArc,e,ih]
    | stutter p =>
      by_cases e : p.1=site <;>
        simp [originalProject,rawProject,Raw.arc,Raw.site,Raw.localEvent,localArc,e,ih]

theorem project_erase [DecidableEq Site] (site : Site) (xs : List (Raw Site I O)) :
    localErase (rawProject site xs) = LanguageTensor.project site (erase xs) := by
  induction xs with
  | nil => rfl
  | cons x xs ih =>
    cases x with
    | visit v =>
      by_cases e : v.site=site <;>
        simp [rawProject,Raw.site,Raw.localEvent,localErase,erase,LanguageTensor.project,e,ih]
    | stutter p =>
      by_cases e : p.1=site <;>
        simp [rawProject,Raw.site,Raw.localEvent,localErase,erase,e,ih]

/-- This is Def. 3.10 expressed on actual original tagged locations:
    every traversal stays in one multiplicand and each projected
    sequence belongs to that multiplicand's embedded language. -/
def ordinaryTensor [DecidableEq Site] (l : Site → Language I O)
    (xs : List (Arc (Port Site I O))) : Prop :=
  (∀ a, a ∈ xs → a.1.1 = a.2.1) ∧
  ∀ i, embedded (l i) (originalProject i xs)

theorem raw_same_site (x : Raw Site I O) : x.arc.1.1 = x.arc.2.1 := by
  cases x <;> rfl

theorem projected_mem [DecidableEq Site] (site : Site)
    (xs : List (Arc (Port Site I O))) (a : Arc (Port Site I O))
    (mem : a ∈ xs) (h : a.1.1 = site) :
    (a.1.2,a.2.2) ∈ originalProject site xs := by
  induction xs with
  | nil => contradiction
  | cons x xs ih =>
    rcases List.mem_cons.mp mem with e|rest
    · subst x
      simp [originalProject,h]
    · by_cases same : x.1.1=site
      · simpa [originalProject,same] using List.mem_cons_of_mem (x.1.2,x.2.2) (ih rest)
      · simpa [originalProject,same] using ih rest

theorem lifted_arc (i : Site) (x : LocalRaw I O) :
    (liftLocal i x).arc = ((i,(localArc x).1),(i,(localArc x).2)) := by
  rcases x with ⟨p,o⟩|p <;> rfl

theorem ordinary_event_lift [DecidableEq Site] (l : Site → Language I O)
    (xs : List (Arc (Port Site I O))) (h : ordinaryTensor l xs)
    (a : Arc (Port Site I O)) (mem : a ∈ xs) :
    ∃ raw : Raw Site I O, raw.arc = a := by
  rcases a with ⟨⟨i,p⟩,⟨j,q⟩⟩
  have same := h.1 _ mem
  change i=j at same
  subst j
  have inProjection := projected_mem i xs ((i,p),(i,q)) mem rfl
  obtain ⟨locals,_,eq⟩ := h.2 i
  rw [← eq] at inProjection
  obtain ⟨u,_,arcEq⟩ := List.mem_map.mp inProjection
  exact ⟨liftLocal i u,by rw [lifted_arc,arcEq]⟩

theorem map_lift_all {A B : Type} (f : A → B) (ys : List B)
    (h : ∀ y, y ∈ ys → ∃ x, f x=y) : ∃ xs : List A, xs.map f=ys := by
  induction ys with
  | nil => exact ⟨[],rfl⟩
  | cons y ys ih =>
    obtain ⟨a,eq⟩ := h y (by simp)
    obtain ⟨as,rest⟩ := ih (fun z mem => h z (List.mem_cons_of_mem _ mem))
    exact ⟨a::as,by simp [eq,rest]⟩

/-- The separately defined ordinary product and the origin-tagged
    tensor witness are exactly the same sets of original-location
    traversals. This lets the quotient contraction use ordinary
    untyped arcs without accidentally erasing a real visit. -/
theorem ordinary_tensor_iff [DecidableEq Site] (l : Site → Language I O)
    (xs : List (Arc (Port Site I O))) :
    ordinaryTensor l xs ↔
      ∃ raw : List (Raw Site I O), raw.map Raw.arc=xs ∧ tensor l (erase raw) := by
  constructor
  · intro h
    obtain ⟨raw,eq⟩ := map_lift_all Raw.arc xs (ordinary_event_lift l xs h)
    refine ⟨raw,eq,?_⟩
    intro i
    obtain ⟨ls,legal,leq⟩ := h.2 i
    have equals : ls.map localArc = (rawProject i raw).map localArc := by
      rw [leq,← eq,project_arc]
    have same := list_localArc_injective _ _ equals
    rw [same,project_erase] at legal
    exact legal
  · rintro ⟨raw,eq,legal⟩
    subst xs
    constructor
    · intro a mem
      obtain ⟨x,_,he⟩ := List.mem_map.mp mem
      rw [← he]
      exact raw_same_site x
    · intro i
      exact ⟨rawProject i raw,by rw [project_erase]; exact legal i,
        (project_arc i raw).symm⟩

/-- The published style of quotient: first apply ordinary interleaving
    to original locations, then project to their classes and close
    under ordinary adjacent contraction. We only observe the final
    strict input→terminal history, not the whole unrestricted language. -/
def ordinaryQuotient [DecidableEq Site] (q : Admissible Site I O E C)
    (l : Site → Language I O) (ys : List (Arc C)) : Prop :=
  ∃ original, ordinaryTensor l original ∧
    Contracts (original.map (fun a => (q.classes.ofPort a.1,q.classes.ofPort a.2))) ys

theorem ordinary_quotient_tagged [DecidableEq Site] (q : Admissible Site I O E C)
    (l : Site → Language I O) (ys : List (Arc C)) :
    ordinaryQuotient q l ys ↔
      ∃ raw : List (Raw Site I O), tensor l (erase raw) ∧
        Contracts (raw.map (classArc q)) ys := by
  constructor
  · rintro ⟨original,legal,contract⟩
    obtain ⟨raw,eq,t⟩ := (ordinary_tensor_iff l original).mp legal
    subst original
    exact ⟨raw,t,by simpa [List.map_map,classArc,Function.comp_def] using contract⟩
  · rintro ⟨raw,t,contract⟩
    exact ⟨raw.map Raw.arc,
      (ordinary_tensor_iff l _).mpr ⟨raw,rfl,t⟩,
      by simpa [List.map_map,classArc,Function.comp_def] using contract⟩

/-- Compatibility with Defs. 3.6, 3.10, 3.11 and ordinary port
    restriction: at all strict exposed histories, the resulting
    ordinary language agrees with the directed theorem. Membership is
    only asserted for histories whose locations are designated by
    entry/exits; no assertion equates the entire quotient language. -/
theorem ordinary_restricted_execution_iff [DecidableEq Site]
    (q : Admissible Site I O E C) (entry : J → Site × I)
    (exits : PublicExits q) (components : Site → Component S I O)
    (s : Site → S) (h : History J E) :
    ordinaryQuotient q (fun j => behavior (components j) (s j))
      (h.map (externalArc q entry exits)) ↔
      accepts (DirectedWiring.hidden ⟨components,q.wire⟩ entry) s h :=
  (ordinary_quotient_tagged q _ _).trans
    (projected_execution_iff q entry exits components s h).symm

/-- The genuine ordinary embedded language is also prefix closed. -/
theorem embedded_prefix (l : Language I O) (a b : List (Arc (I ⊕ O)))
    (h : embedded l (a++b)) : embedded l a := by
  obtain ⟨raw,legal,e⟩ := h
  obtain ⟨xs,ys,eq,left,right⟩ := map_split localArc raw a b e
  subst raw
  refine ⟨xs,?_,left⟩
  rw [localErase_append] at legal
  exact l.prefixClosed _ _ legal

/-- Use only inlet-free quotient classes as the terminal label type.
    Unlike using the entire class type for E, this guarantees every
    possible exposed terminal label really has a terminal class. -/
def Sink (m : ClassMap Site I O C) :=
  {k : C // ∀ i p, m.inlet i p ≠ k}

/-- Refined version of DirectedQuotient.fromClasses which retains
    exactly the terminal classes as exit labels. -/
noncomputable def terminalRouting (m : ClassMap Site I O C) (h : branchless m) :
    Admissible Site I O (Sink m) C := by
  classical
  let dest : C → Position Site I (Sink m) := fun k =>
    if ex : ∃ pair : Site × I, m.inlet pair.1 pair.2 = k then
      .inlet (Classical.choose ex).1 (Classical.choose ex).2
    else .exit ⟨k,fun i p eq => ex ⟨(i,p),eq⟩⟩
  refine ⟨m,dest,?_⟩
  intro k i p
  by_cases ex : ∃ pair : Site × I, m.inlet pair.1 pair.2 = k
  · have witness := Classical.choose_spec ex
    simp only [dest,dif_pos ex]
    constructor
    · intro eq; cases eq; exact witness
    · intro hit
      obtain ⟨a,b⟩ := h _ _ i p (witness.trans hit.symm)
      rw [a,b]
  · simp only [dest,dif_neg ex]
    constructor
    · intro impossible; contradiction
    · intro hit; exact (ex ⟨(i,p),hit⟩).elim

/-- Each terminal label identifies precisely its own inlet-free class. -/
noncomputable def allSinkExits (m : ClassMap Site I O C) (h : branchless m) :
    PublicExits (terminalRouting m h) := by
  classical
  refine ⟨Subtype.val,?_,?_⟩
  · intro o
    have no : ¬ ∃ pair : Site × I, m.inlet pair.1 pair.2 = o.val :=
      fun ⟨⟨i,p⟩,e⟩ => o.property i p e
    simp only [terminalRouting,dif_neg no]
    rfl
  · intro k o e
    by_cases ex : ∃ pair : Site × I, m.inlet pair.1 pair.2 = k
    · simp only [terminalRouting,dif_pos ex] at e
      contradiction
    · simp only [terminalRouting,dif_neg ex] at e
      cases e
      rfl

/-- Distinct exposed entries and distinct terminal classes embed as
    actual distinct public locations. Port-category tags are retained,
    so inputs and outputs cannot be accidentally identified. -/
def publicLocation (q : Admissible Site I O E C)
    (entry : J → Site × I) (exits : PublicExits q) : J ⊕ E → C
  | .inl i => q.classes.inlet (entry i).1 (entry i).2
  | .inr o => exits.location o

theorem public_locations_distinct (q : Admissible Site I O E C)
    (entry : J → Site × I) (exits : PublicExits q)
    (inject : Function.Injective entry) :
    Function.Injective (publicLocation q entry exits) := by
  intro a b e
  cases a with
  | inl i =>
    cases b with
    | inl j =>
      have same := q.unique_inlet (entry i).1 (entry i).2 (entry j).1 (entry j).2 e
      exact congrArg Sum.inl (inject (Prod.ext same.1 same.2))
    | inr o => exact (public_input_output_disjoint q exits (entry i).1 (entry i).2 o e).elim
  | inr o =>
    cases b with
    | inl j => exact (public_input_output_disjoint q exits (entry j).1 (entry j).2 o e.symm).elim
    | inr r =>
      have a := exits.terminal o
      have b := exits.terminal r
      change exits.location o = exits.location r at e
      rw [e] at a
      have same := a.symm.trans b
      cases same
      rfl

/-- A concrete specialization to Chung's actual equivalence classes of
    original tagged locations, under Ani's at-most-one-inlet rule.
    Choosing only inlet-free classes as E makes the PublicExits premise
    realizable even for wiring in which other classes are inlets. -/
noncomputable def quotientRouting (r : Setoid (Port Site I O))
    (h : ∀ i p j q, r.r (i,.inl p) (j,.inl q) → i=j ∧ p=q) :
    Admissible Site I O (Sink (quotientClasses r)) (Quotient r) :=
  terminalRouting (quotientClasses r) ((quotient_branchless_iff r).mpr h)

noncomputable def quotientExits (r : Setoid (Port Site I O))
    (h : ∀ i p j q, r.r (i,.inl p) (j,.inl q) → i=j ∧ p=q) :
    PublicExits (quotientRouting r h) :=
  allSinkExits (quotientClasses r) ((quotient_branchless_iff r).mpr h)

/-- The full ordinary quotient projection theorem instantiated for
    actual quotient classes, not merely assumed routing labels. -/
theorem quotient_projection [DecidableEq Site] (r : Setoid (Port Site I O))
    (hbranch : ∀ i p j q, r.r (i,.inl p) (j,.inl q) → i=j ∧ p=q)
    (entry : J → Site × I) (components : Site → Component S I O)
    (s : Site → S) (h : History J (Sink (quotientClasses r))) :
    ordinaryQuotient (quotientRouting r hbranch)
      (fun j => behavior (components j) (s j))
      (h.map (externalArc (quotientRouting r hbranch) entry (quotientExits r hbranch))) ↔
      accepts (DirectedWiring.hidden ⟨components,(quotientRouting r hbranch).wire⟩ entry) s h :=
  ordinary_restricted_execution_iff (quotientRouting r hbranch) entry
    (quotientExits r hbranch) components s h

#print axioms embedded_prefix
#print axioms public_locations_distinct
#print axioms allSinkExits
#print axioms quotient_projection

#print axioms ordinary_tensor_iff
#print axioms ordinary_quotient_tagged
#print axioms ordinary_restricted_execution_iff

#print axioms embedded_is_gizmo

#print axioms path_to_route
#print axioms route_to_path
#print axioms groups_to_expands
#print axioms expands_to_groups
#print axioms contracted_iff
#print axioms projected_execution_iff

#print axioms contraction_blocks
end PriorArt.ChungCompatibility
