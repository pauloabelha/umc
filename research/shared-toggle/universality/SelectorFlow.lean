import Selector

/-!
# No spacing rule inside the selector

Place the whole batch at the first inlet. A move advances one helper
through one lever. The helper may wait on any intervening wire, and a
recycled helper may rejoin the inlet while others are still in flight.
A wire reaching the end of the chain leads to the selected exit.

There is a legal serial execution by the carry calculation. Distinct
enabled lever contacts commute. Moving any legal contact to the front
therefore shortens an existing completion by exactly one step. This is
the abelian network argument with an explicit bound on every execution.
-/

namespace MarbleRelay.Selector.Flow

inductive Port where
  | inlet (i : Nat)
  | barrel
  | selected
  deriving DecidableEq

abbrev Bank := Nat → Option Gate
abbrev Bag := Port → Nat
structure State where
  bank : Bank
  bag : Bag

def add (v : Bag) (p : Port) : Bag :=
  fun x => v x + if x = p then 1 else 0

def turn (b : Bank) (i : Nat) : Bank :=
  fun j => if j = i then (b i).map (fun g => {g with right := !g.right}) else b j

def target (i : Nat) : Option Gate → Port
  | none => .selected
  | some ⟨_,true⟩ => .inlet (i+1)
  | some ⟨true,false⟩ => .barrel
  | some ⟨false,false⟩ => .inlet 0

def fire (s : State) (i : Nat) : State :=
  ⟨turn s.bank i,
   add (fun p => s.bag p - if p = .inlet i then 1 else 0) (target i (s.bank i))⟩

inductive Step : State → State → Prop
  | move {s} (i : Nat) (ready : 0 < s.bag (.inlet i)) : Step s (fire s i)

inductive Path : State → Nat → State → Prop
  | nil (s : State) : Path s 0 s
  | more {a b c n} : Step a b → Path b n c → Path a (n+1) c

def Terminal (s : State) : Prop := ∀ t, ¬ Step s t

/-- Every possible choice advances, and every maximal sequence lands
    at the specified terminal state in exactly the specified length. -/
inductive Drains (t : State) : Nat → State → Prop
  | done : Terminal t → Drains t 0 t
  | more {s n} : (∃ u, Step s u) → (∀ u, Step s u → Drains t n u) → Drains t (n+1) s

private theorem commute (s : State) {i j : Nat} (ne : i ≠ j)
    (hi : 0 < s.bag (.inlet i)) (hj : 0 < s.bag (.inlet j)) :
    fire (fire s i) j = fire (fire s j) i := by
  unfold fire
  congr 1
  · funext x
    by_cases a : x = i
    · subst x
      simp [turn,ne]
    · simp [turn,a,Ne.symm ne]
  · funext x
    simp only [add,turn,if_neg ne,if_neg (Ne.symm ne)]
    by_cases a : x = .inlet i
    · subst x
      simp only [ite_true,Port.inlet.injEq,if_neg ne]
      omega
    · by_cases b : x = .inlet j
      · subst x
        simp only [ite_true,Port.inlet.injEq,if_neg (Ne.symm ne)]
        omega
      · simp only [if_neg a,if_neg b,Nat.sub_zero]
        omega

private theorem still (s : State) {i j : Nat} (ne : i ≠ j)
    (h : 0 < s.bag (.inlet i)) : 0 < (fire s j).bag (.inlet i) := by
  simp only [fire,add,Port.inlet.injEq,if_neg ne,Nat.sub_zero]
  omega

private theorem diamond {a b c : State} (ab : Step a b) (ac : Step a c) :
    b = c ∨ ∃ d, Step b d ∧ Step c d := by
  cases ab with
  | move i hi =>
    cases ac with
    | move j hj =>
      by_cases eq : i = j
      · subst j
        exact .inl rfl
      refine .inr ⟨_, .move j (still _ (Ne.symm eq) hj), ?_⟩
      rw [commute _ eq hi hj]
      exact .move i (still _ eq hi)

private theorem first {a b t n} (p : Path a (n+1) t) (halt : Terminal t) (s : Step a b) :
    Path b n t := by
  induction n generalizing a b with
  | zero =>
    cases p with
    | more q tail =>
      cases tail
      rcases diamond s q with e | ⟨_,_,r⟩
      · exact e.symm ▸ .nil _
      · exact (halt _ r).elim
  | succ n ih =>
    cases p with
    | more q tail =>
      rcases diamond s q with e | ⟨_,l,r⟩
      · exact e.symm ▸ tail
      · exact .more l (ih tail r)

theorem all_schedules {a t n} (p : Path a n t) (halt : Terminal t) : Drains t n a := by
  induction n generalizing a with
  | zero => cases p; exact .done halt
  | succ n ih =>
    refine .more ?_ (fun u s => ih (first p halt s))
    cases p with
    | more q _ => exact ⟨_,q⟩

private theorem join {a b c i j} (p : Path a i b) (q : Path b j c) : Path a (j+i) c := by
  induction p with
  | nil => exact q
  | more s _ ih => exact .more s (ih q)

private theorem hop (b : Bank) (v : Bag) (i : Nat) :
    Step ⟨b,add v (.inlet i)⟩ ⟨turn b i,add v (target i (b i))⟩ := by
  have eq : fire ⟨b,add v (.inlet i)⟩ i = ⟨turn b i,add v (target i (b i))⟩ := by
    simp [fire,add]
  rw [← eq]
  exact .move i (by simp [add])

/-- Install the chain starting at index d, keeping all earlier positions. -/
private def mount (b : Bank) (d : Nat) (s : List Gate) : Bank :=
  fun i => if i < d then b i else s[i-d]?

private theorem at_start (b : Bank) (d : Nat) (s : List Gate) :
    mount b d s d = s[0]? := by simp [mount]

private theorem turned (b : Bank) (d : Nat) (a x : Bool) (s : List Gate) :
    turn (mount b d (⟨a,x⟩ :: s)) d = mount b d (⟨a,!x⟩ :: s) := by
  funext i
  by_cases eq : i = d
  · subst i
    simp [turn,mount]
  · by_cases h : i < d
    · simp [turn,mount,h,eq]
    · obtain ⟨n,hn⟩ : ∃ n, i-d = n+1 := ⟨i-d-1,by omega⟩
      simp [turn,mount,h,eq,hn]

private theorem tail (b : Bank) (d : Nat) (g : Gate) (s : List Gate) :
    mount b d (g::s) = mount (mount b d [g]) (d+1) s := by
  funext i
  by_cases low : i < d
  · have h : i < d+1 := by omega
    simp [mount,low,h]
  · by_cases eq : i = d
    · subst i
      simp [mount]
    · have h : ¬ i < d+1 := by omega
      have f : i-d = i-(d+1)+1 := by omega
      simp [mount,low,h,f]

private def port : Exit → Port
  | .left false => .inlet 0
  | .left true => .barrel
  | .selected => .selected

private theorem lift (s : List Gate) (b : Bank) (d : Nat) (v : Bag) :
    ∃ n, Path ⟨mount b d s, add v (.inlet d)⟩ n
      ⟨mount b d (walk s).2, add v (port (walk s).1)⟩ := by
  have step := hop (mount b d s) v d
  rw [at_start] at step
  induction s generalizing b d with
  | nil =>
    have same : turn (mount b d []) d = mount b d [] := by
      funext i
      by_cases hi : i = d
      · subst i
        simp [turn,mount]
      · simp [turn,hi]
    rw [same] at step
    exact ⟨1,.more step (.nil _)⟩
  | cons g gs ih =>
    obtain ⟨a,x⟩ := g
    rw [turned] at step
    cases x with
    | false =>
      cases a <;> exact ⟨1,.more step (.nil _)⟩
    | true =>
      let prefixBank := mount b d [⟨a,false⟩]
      obtain ⟨n,p⟩ := ih prefixBank (d+1) (by rw [← at_start]; exact hop _ _ _)
      rw [tail b d ⟨a,!true⟩ gs] at step
      simp only [walk]
      rw [tail b d ⟨a,false⟩ (walk gs).2]
      cases a <;> exact ⟨n+1,.more step p⟩

private def install (s : List Gate) := mount (fun _ => none) 0 s
private def waiting (n z : Nat) : Bag
  | .inlet 0 => n
  | .barrel => z
  | _ => 0

private theorem inlet (n z : Nat) : add (waiting n z) (.inlet 0) = waiting (n+1) z := by
  funext p
  cases p with
  | inlet i => cases i <;> rfl
  | _ => rfl

private theorem barrel (n z : Nat) : add (waiting n z) .barrel = waiting n (z+1) := by
  funext p
  cases p with
  | inlet i => cases i <;> rfl
  | _ => rfl

private theorem serial {s t xs} (p : Lap s xs t) (z : Nat) :
    ∃ n, Path ⟨install s,waiting (xs.count true+1) z⟩ n
      ⟨install t,add (waiting 0 (z + xs.count true)) .selected⟩ := by
  induction p generalizing z with
  | @last s t h =>
    have q := lift s (fun _ => none) 0 (waiting 0 z)
    rw [h,inlet] at q
    exact q
  | @more s v t a xs h _ ih =>
    cases a with
    | false =>
      obtain ⟨i,p⟩ := lift s (fun _ => none) 0 (waiting (xs.count true) z)
      rw [h,inlet] at p
      simp only [port,inlet] at p
      obtain ⟨j,q⟩ := ih z
      simp
      exact ⟨j+i,join p q⟩
    | true =>
      obtain ⟨i,p⟩ := lift s (fun _ => none) 0 (waiting (xs.count true + 1) z)
      rw [h,inlet] at p
      simp only [port,barrel] at p
      obtain ⟨j,q⟩ := ih (z+1)
      rw [List.count_cons_self,show z + (xs.count true+1) = z+1+xs.count true by omega]
      exact ⟨j+i,join p q⟩

def start (m : Nat) : State := ⟨install (make m),waiting m 0⟩
def finish (m : Nat) : State := ⟨install (make m), add (waiting 0 (m-1)) .selected⟩

theorem all_orders (m : Nat) (h : 0 < m) :
    ∃ n, Drains (finish m) n (start m) := by
  obtain ⟨n,p⟩ := serial (cycle m) 0
  rw [count,Nat.sub_add_cancel h,Nat.zero_add] at p
  refine ⟨n,all_schedules p ?_⟩
  intro u s
  cases s with
  | move i ready => cases i <;> cases ready

/-- Reaching the last carry has put every traversed lever back into
    its initial orientation. -/
private theorem cleared {s t : List Gate} (h : walk s = (.selected,t)) :
    ∀ g ∈ t, g.right = false := by
  induction s generalizing t with
  | nil =>
    cases h
    simp
  | cons g s ih =>
    obtain ⟨a,b⟩ := g
    cases b with
    | false => cases h
    | true =>
      cases e : walk s with
      | mk out u =>
        rw [walk,e] at h
        cases h
        intro g hg
        rcases List.mem_cons.mp hg with rfl | mem
        · rfl
        · exact ih e g mem

private theorem reset {s t xs} (p : Lap s xs t) : ∀ g ∈ t, g.right = false := by
  induction p with
  | last h => exact cleared h
  | more _ _ ih => exact ih

private theorem no_right {m i g} (h : (finish m).bank i = some g) : g.right = false := by
  simp [finish,install,mount] at h
  exact reset (cycle m) g (List.mem_of_getElem? h)

private theorem empty (m i : Nat) : (finish m).bag (.inlet i) = 0 := by
  cases i <;> rfl

/-- The last contact cannot have used a left exit, which would leave
    its lever pointing right for the next visitor. Nor can it have sent
    a marble to another inlet. Only a final carry is possible. -/
private theorem last {s : State} {m : Nat} (p : Step s (finish m)) :
    s.bag .selected = 0 := by
  generalize eq : finish m = t at p
  cases p with
  | move i _ =>
    have bank := congrArg (fun z => z.bank i) eq
    have exit := congrArg (fun z => z.bag .selected) eq
    have inletNext := congrArg (fun z => z.bag (.inlet (i+1))) eq
    cases h : s.bank i with
    | none =>
      change 1 = (s.bag .selected - 0) +
        (if Port.selected = target i (s.bank i) then 1 else 0) at exit
      rw [h,target,if_pos rfl] at exit
      exact (Nat.succ.inj exit).symm
    | some g =>
      obtain ⟨a,b⟩ := g
      cases b with
      | false =>
        have off : (finish m).bank i = some ⟨a,true⟩ := by
          change (finish m).bank i = turn s.bank i i at bank
          rw [turn,if_pos rfl,h] at bank
          exact bank
        cases no_right off
      | true =>
        change (finish m).bag (.inlet (i+1)) =
          (s.bag (.inlet (i+1)) - if Port.inlet (i+1) = .inlet i then 1 else 0) +
          (if Port.inlet (i+1) = target i (s.bank i) then 1 else 0) at inletNext
        rw [empty,h] at inletNext
        cases a <;> rw [target,if_pos rfl] at inletNext <;> cases inletNext

private theorem persists {s t} (p : Step s t) (positive : 0 < s.bag .selected) :
    0 < t.bag .selected := by
  cases p with
  | move i _ => simp [fire,add]; omega

private theorem drained {s m n} (p : Drains (finish m) n s)
    (positive : 0 < s.bag .selected) : s = finish m := by
  induction p with
  | done => rfl
  | more next _ ih =>
    obtain ⟨u,q⟩ := next
    have eq := ih u q (persists q positive)
    rw [eq] at q
    have := last q
    exact (Nat.ne_of_gt positive this).elim

/-- As soon as the selected output is reached, every other helper has
    left the selector and every lever is reset. No lower bound on the
    transit time of that helper is needed for reuse. -/
theorem selection_last {m i : Nat} {s : State} (h : 0 < m) (p : Path (start m) i s)
    (positive : 0 < s.bag .selected) : s = finish m := by
  have continuation {a t u k n} (path : Path a k u) (drain : Drains t n a) :
      ∃ j, Drains t j u := by
    induction path generalizing n with
    | nil => exact ⟨_,drain⟩
    | more q _ ih =>
      cases drain with
      | done stop => exact (stop _ q).elim
      | more _ next => exact ih (next _ q)
  obtain ⟨_,d⟩ := all_orders m h
  obtain ⟨_,left⟩ := continuation p d
  exact drained left positive

#print axioms all_schedules
#print axioms all_orders
#print axioms selection_last
end MarbleRelay.Selector.Flow
