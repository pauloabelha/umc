import Selector

/-!
# No spacing rule inside the selector

Place the whole batch at the first inlet. A move advances one helper
through one lever. The helper may wait on any intervening wire, and a
recycled helper may rejoin the inlet while others are still in flight.
A wire reaching the end of the chain leads to the selected exit.

The proof has three parts. A commuting square lets us move any enabled
contact to the front of a terminating execution without changing its
length or endpoint. A serial execution with k levers takes exactly
2^(k+1) − 1 contacts, including delivery to the selected outlet. Finally,
only selection can be the last contact. The next batch may therefore
start as soon as that marble arrives.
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

/-! ## I. A commuting square preserves the length of a completion -/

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

/-- Helpers at the same inlet are interchangeable. Otherwise the two
    contacts remain enabled and can occur in either order. -/
private theorem diamond {a b c : State} (ab : Step a b) (ac : Step a c) :
    b = c ∨ ∃ d, Step b d ∧ Step c d := by
  obtain ⟨i,hi⟩ := ab
  obtain ⟨j,hj⟩ := ac
  by_cases eq : i = j
  · subst j
    exact .inl rfl
  refine .inr ⟨_, .move j (still _ (Ne.symm eq) hj), ?_⟩
  rw [commute _ eq hi hj]
  exact .move i (still _ eq hi)

/-- Knowing how to finish after one particular move suffices. If another
    move occurs first, close the square and apply the same argument to a
    completion shorter by one contact. -/
private theorem Drains.prepend {a b t n} (d : Drains t n b) (ab : Step a b) :
    Drains t (n+1) a := by
  induction d generalizing a with
  | done stop =>
    refine .more ⟨_,ab⟩ fun c ac => ?_
    rcases diamond ac ab with rfl | ⟨_,_,bad⟩
    · exact .done stop
    · exact (stop _ bad).elim
  | more enabled next ih =>
    refine .more ⟨_,ab⟩ fun c ac => ?_
    rcases diamond ac ab with rfl | ⟨u,cu,bu⟩
    · exact .more enabled next
    · exact ih u bu cu

theorem all_schedules {a t n} (p : Path a n t) (halt : Terminal t) : Drains t n a := by
  induction p with
  | nil => exact .done halt
  | more step _ ih => exact (ih halt).prepend step

/-- An interrupted run retains a finite completion for every order. -/
theorem Drains.suffix {a t u n k} (d : Drains t n a) (p : Path a k u) :
    ∃ j, Drains t j u := by
  induction p generalizing n with
  | nil => exact ⟨_,d⟩
  | more step _ ih =>
    cases d with
    | done stop => exact (stop _ step).elim
    | more _ next => exact ih (next _ step)

/-- The only point where the execution can stop is its endpoint. -/
theorem Drains.eq_of_terminal {a t : State} {n : Nat} (d : Drains t n a)
    (stuck : Terminal a) : a = t := by
  cases d with
  | done => rfl
  | more enabled _ =>
    obtain ⟨_,step⟩ := enabled
    exact (stuck _ step).elim

/-- The universal statement includes existence of an actual path. -/
theorem Drains.completion {a t n} (d : Drains t n a) : Path a n t ∧ Terminal t := by
  induction d with
  | done stop => exact ⟨.nil _,stop⟩
  | more enabled _ ih =>
    obtain ⟨u,step⟩ := enabled
    obtain ⟨path,stop⟩ := ih u step
    exact ⟨.more step path,stop⟩

/-! ## II. Count a single serial execution -/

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

/-- Each lever whose next turn goes right holds one unit of credit.
    A left turn pays for itself and deposits the credit for the right
    turn. Selection has its own single contact at the terminal wire. -/
private def credits : List Gate → Nat
  | [] => 0
  | g :: gs => g.right.toNat + credits gs

private def charge : Exit → Nat
  | .left _ => 2
  | .selected => 1

/-- Lift a whole serial passage to individual contacts. The cost, plus
    any credit left in the bank, equals the starting credit plus the
    charge for this passage. -/
private theorem lift (s : List Gate) (b : Bank) (d : Nat) (v : Bag) :
    ∃ n, Path ⟨mount b d s, add v (.inlet d)⟩ n
      ⟨mount b d (walk s).2, add v (port (walk s).1)⟩ ∧
      n + credits (walk s).2 = credits s + charge (walk s).1 := by
  induction s generalizing b d with
  | nil =>
    have same : turn (mount b d []) d = mount b d [] := by
      funext i
      by_cases hi : i = d
      · subst i
        simp [turn,mount]
      · simp [turn,hi]
    have step := hop (mount b d []) v d
    rw [at_start,same] at step
    exact ⟨1,.more step (.nil _),rfl⟩
  | cons g gs ih =>
    obtain ⟨a,x⟩ := g
    have step := hop (mount b d (⟨a,x⟩ :: gs)) v d
    rw [at_start,turned] at step
    cases x with
    | false =>
      cases a <;> exact ⟨1,.more step (.nil _),by simp [walk,credits,charge]; omega⟩
    | true =>
      obtain ⟨n,p,cost⟩ := ih (mount b d [⟨a,false⟩]) (d+1)
      rw [tail b d ⟨a,!true⟩ gs] at step
      simp only [walk]
      rw [tail b d ⟨a,false⟩ (walk gs).2]
      refine ⟨n+1,?_,?_⟩
      · cases a <;> exact .more step p
      · simp [credits]
        omega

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

/-- Each left turn either recycles a helper or sends it to the barrel.
    Until the final carry we must retain one helper for selection. -/
private theorem serial {s t xs} (p : Lap s xs t) (z : Nat) :
    ∃ n, Path ⟨install s,waiting (xs.count true+1) z⟩ n
      ⟨install t,add (waiting 0 (z + xs.count true)) .selected⟩ ∧
      n + credits t = credits s + 2*xs.length + 1 := by
  induction p generalizing z with
  | @last s t h =>
    have q := lift s (fun _ => none) 0 (waiting 0 z)
    rw [h,inlet] at q
    exact q
  | @more s v t a xs h _ ih =>
    cases a with
    | false =>
      obtain ⟨i,p,c⟩ := lift s (fun _ => none) 0 (waiting (xs.count true) z)
      rw [h,inlet] at p
      simp only [port,inlet] at p
      obtain ⟨j,q,d⟩ := ih z
      simp only [h,charge] at c
      simp
      exact ⟨j+i,join p q,by omega⟩
    | true =>
      obtain ⟨i,p,c⟩ := lift s (fun _ => none) 0 (waiting (xs.count true + 1) z)
      rw [h,inlet] at p
      simp only [port,barrel] at p
      obtain ⟨j,q,d⟩ := ih (z+1)
      rw [List.count_cons_self,show z + (xs.count true+1) = z+1+xs.count true by omega]
      simp only [h,charge] at c
      exact ⟨j+i,join p q,by rw [List.length_cons]; omega⟩

def start (m : Nat) : State := ⟨install (make m),waiting m 0⟩
def finish (m : Nat) : State := ⟨install (make m), add (waiting 0 (m-1)) .selected⟩

/-- A bank of k levers makes 2^k − 1 left turns and as many right turns.
    Counting the final selected outlet gives 2^(k+1) − 1 contacts in
    *every* order. The initial and final credits cancel. -/
theorem exact_orders (m : Nat) (h : 0 < m) :
    Drains (finish m) (2 ^ ((make m).length + 1) - 1) (start m) := by
  obtain ⟨n,p,cost⟩ := serial (cycle m) 0
  have eq : n = 2 ^ ((make m).length + 1) - 1 := by
    rw [Nat.pow_succ,← period]
    omega
  rw [count,Nat.sub_add_cancel h,Nat.zero_add,eq] at p
  refine all_schedules p ?_
  intro u s
  cases s with
  | move i ready => cases i <;> cases ready

/-- Work is linear in batch size. For m > 1 the power of two given
    by the width of m−1 lies between m and 2(m−1). When m is a power
    of two the only possible value is m, giving the lower bound. When
    m−1 is a power of two the only possible value is 2(m−1), giving
    the upper bound. The empty chain handles m = 1 in one contact. -/
theorem linear_work (m : Nat) (h : 0 < m) :
    ∃ n, Drains (finish m) n (start m) ∧ 2*m - 1 ≤ n ∧ n ≤ max 1 (4*m-5) := by
  refine ⟨_,exact_orders m h,?_⟩
  have width (a : Nat) :
      a < 2^(digits a).length ∧ 2^(digits a).length ≤ max 1 (2*a) := by
    induction a using digits.induct with
    | case1 => rw [digits]; decide
    | case2 n ih =>
      rw [digits,List.length_append,List.length_singleton,Nat.pow_succ]
      constructor <;> omega
  have := width (m-1)
  dsimp only [make]
  rw [Nat.pow_succ]
  constructor <;> omega

theorem all_orders (m : Nat) (h : 0 < m) :
    ∃ n, Drains (finish m) n (start m) := ⟨_,exact_orders m h⟩

/-! ## III. Selection is the last contact -/

private theorem no_right {m i g} (h : (finish m).bank i = some g) : g.right = false := by
  simp [finish,install,mount] at h
  exact ready _ _ (List.mem_of_getElem? h)

private theorem empty (m i : Nat) : (finish m).bag (.inlet i) = 0 := by
  cases i <;> rfl

/-- The last contact cannot be a left turn, since every lever is reset.
    A right turn would leave a marble at the next inlet. Only delivery
    to the selected outlet remains possible. -/
private theorem last {s : State} {m : Nat} (p : Step s (finish m)) :
    s.bag .selected = 0 := by
  generalize eq : finish m = t at p
  obtain ⟨i,_⟩ := p
  cases h : s.bank i with
  | none =>
    have out := congrArg (fun z => z.bag .selected) eq
    simp only [finish,fire,add,h,target] at out
    exact (Nat.succ.inj out).symm
  | some g =>
    obtain ⟨a,b⟩ := g
    cases b with
    | false =>
      have off : (finish m).bank i = some ⟨a,true⟩ := by rw [eq]; simp [fire,turn,h]
      cases no_right off
    | true =>
      have next := empty m (i+1)
      rw [eq] at next
      simp only [fire,add,h,target] at next
      cases next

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
  obtain ⟨_,d⟩ := all_orders m h
  obtain ⟨_,left⟩ := d.suffix p
  exact drained left positive

#print axioms Drains.eq_of_terminal
#print axioms Drains.suffix
#print axioms Drains.completion
#print axioms all_schedules
#print axioms exact_orders
#print axioms linear_work
#print axioms all_orders
#print axioms selection_last
end MarbleRelay.Selector.Flow
