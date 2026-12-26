import RegisterALUWord

/-! Static two-output caller marker bank. A marked caller occupies a literal S/L
pair; blind set, skipped-marker restoration and twin clearing use two auxiliary pairs.
No runtime caller index steers the marble. -/
namespace MarbleCore.ReadMarker
open PriorArt Certificate Common HierarchicalReceipt ScopedHierarchy RippleSeries RippleMeter

def marker : Circuit :=
  ⟨[⟨sl,[.inlet 0 1,.exit 0,.inlet 1 0]⟩,
     ⟨sl,[.inlet 3 1,.inlet 3 1,.inlet 0 0]⟩,
     ⟨sl,[.exit 1,.inlet 2 1,.inlet 3 0]⟩,
     ⟨sl,[.inlet 5 1,.inlet 0 1,.inlet 2 0]⟩,
     ⟨sl,[.exit 3,.inlet 4 1,.inlet 5 0]⟩,
     ⟨sl,[.exit 2,.inlet 0 1,.inlet 4 0]⟩],4⟩
def state (b : Bool) : List Nat := [b.toNat,b.toNat,1,1,1,1]
def arm : Position := .inlet 2 1
def scan : Position := .inlet 1 1
def clear : Position := .inlet 4 1

theorem size : marker.sites.length = 6 := by decide
theorem marker_valid : FlatImport.validSL marker = true := by decide
theorem arm_meter : meter marker 6 ⟨arm,state false⟩ = some ⟨⟨.exit 1,state true⟩,3,3⟩ := by decide
theorem skip_meter : meter marker 12 ⟨scan,state false⟩ = some ⟨⟨.exit 2,state false⟩,6,6⟩ := by decide
theorem hit_meter : meter marker 2 ⟨scan,state true⟩ = some ⟨⟨.exit 0,state false⟩,1,1⟩ := by decide
theorem clear_meter : meter marker 10 ⟨clear,state true⟩ = some ⟨⟨.exit 3,state false⟩,5,5⟩ := by decide

def scanEntry : Nat → Position
  | 0 => .exit 0
  | n+1 => .inlet (6*n+1) 1
def callerEntry (i : Nat) : Position := .inlet (6*i+2) 1
def clearEntry (i : Nat) : Position := .inlet (6*i+4) 1
def connect (_total i : Nat) : Nat → Position
  | 0 => .exit (3*i+1)
  | 1 => .exit (3*i+2)
  | 2 => scanEntry i
  | _ => .exit (3*i+3)

/-- Fault exit 0; for each caller, three distinct exits hit, arm, clear.
Actual scan chain goes from newest marker to oldest, with exact
position indices and ready-state restoration. -/
def bankAux (total : Nat) : Nat → Circuit
  | 0 => ⟨[],3*total+1⟩
  | n+1 => attach (bankAux total n) marker (connect total n)
def bank (n : Nat) := bankAux n n
def store : Nat → Option Nat → List Nat
  | 0,_ => []
  | n+1,i => store n i ++ state (i == some n)

@[simp] theorem bank_length (total n : Nat) : (bankAux total n).sites.length = 6*n := by
  induction n with
  | zero => rfl
  | succ n ih => simp [bankAux,attach,size,ih]; omega
@[simp] theorem store_length (n : Nat) (i : Option Nat) : (store n i).length = 6*n := by
  induction n with
  | zero => rfl
  | succ n ih => simp [store,state,ih]; omega

theorem store_absent (n i : Nat) (h : n ≤ i) : store n (some i) = store n none := by
  induction n with
  | zero => rfl
  | succ n ih =>
    have ne : i ≠ n := by omega
    simp [store,ih (by omega),show (i == n) = false from by simp [ne]]

theorem arm_bank (total n i : Nat) (h : i < n) :
    meter (bankAux total n) 6 ⟨callerEntry i,store n none⟩ =
      some ⟨⟨.exit (3*i+2),store n (some i)⟩,3,3⟩ := by
  induction n with
  | zero => omega
  | succ n ih =>
    let hi := bankAux total n
    have len : (store n none).length = hi.sites.length := by simp [hi]
    by_cases eq : i = n
    · subst i
      have low := low_meter hi marker (connect total n) (store n none) len 6 _ _ arm_meter
      simpa [bankAux,hi,liftResult,liftLow,shiftPos,callerEntry,arm,connect,store,store_absent n n (Nat.le_refl _)] using low
    · have old := ih (by omega)
      have high := high_meter hi marker (connect total n) (state false) 6 _ _ len old
      simpa [bankAux,hi,liftResult,liftHigh,store,show (i == n) = false from by simp [eq]] using high

theorem return_bank (total n i : Nat) (h : i < n) :
    meter (bankAux total n) (12*(n-1-i)+2) ⟨scanEntry n,store n (some i)⟩ =
      some ⟨⟨.exit (3*i+1),store n none⟩,6*(n-1-i)+1,6*(n-1-i)+1⟩ := by
  induction n with
  | zero => omega
  | succ n ih =>
    let hi := bankAux total n
    have len : (store n (some i)).length = hi.sites.length := by simp [hi]
    by_cases eq : i = n
    · subst i
      have low := low_meter hi marker (connect total n) (store n (some n)) len 2 _ _ hit_meter
      simpa [bankAux,hi,liftResult,liftLow,shiftPos,scanEntry,scan,connect,store,store_absent n n (Nat.le_refl _)] using low
    · have ilt : i < n := by omega
      have low := low_meter hi marker (connect total n) (store n (some i)) len 12 _ _ skip_meter
      have low' : meter (bankAux total (n+1)) 12 ⟨scanEntry (n+1),store (n+1) (some i)⟩ =
          some ⟨⟨scanEntry n,store n (some i) ++ state false⟩,6,6⟩ := by
        simpa [bankAux,hi,liftResult,liftLow,shiftPos,scanEntry,scan,connect,store,show (i == n) = false from by simp [eq]] using low
      have high := high_meter hi marker (connect total n) (state false)
        (12*(n-1-i)+2) _ _ len (ih ilt)
      have high' : meter (bankAux total (n+1)) (12*(n-1-i)+2)
          ⟨scanEntry n,store n (some i) ++ state false⟩ =
          some ⟨⟨.exit (3*i+1),store (n+1) none⟩,6*(n-1-i)+1,6*(n-1-i)+1⟩ := by
        simpa [bankAux,hi,liftResult,liftHigh,store] using high
      have result := meter_append _ _ _ _ _ _ low' high'
      have k : 12+ (12*(n-1-i)+2) = 12*(n+1-1-i)+2 := by omega
      have a : 6+(6*(n-1-i)+1) = 6*(n+1-1-i)+1 := by omega
      simpa only [k,a] using result

theorem clear_bank (total n i : Nat) (h : i < n) :
    meter (bankAux total n) 10 ⟨clearEntry i,store n (some i)⟩ =
      some ⟨⟨.exit (3*i+3),store n none⟩,5,5⟩ := by
  induction n with
  | zero => omega
  | succ n ih =>
    let hi := bankAux total n
    have len : (store n (some i)).length = hi.sites.length := by simp [hi]
    by_cases eq : i=n
    · subst i
      have low := low_meter hi marker (connect total n) (store n (some n)) len 10 _ _ clear_meter
      simpa [bankAux,hi,liftResult,liftLow,shiftPos,clearEntry,clear,connect,store,store_absent n n (Nat.le_refl _)] using low
    · have old := ih (by omega)
      have high := high_meter hi marker (connect total n) (state false) 10 _ _ len old
      simpa [bankAux,hi,liftResult,liftHigh,store,show (i == n) = false from by simp [eq]] using high

/-- Standalone first-exit guarantee; split at explicit callee request.
The bank is not an abstract caller stack: its marker sites are conserved. -/
theorem return_first (n i : Nat) (h : i < n) :
    FirstExit (advance (bank n)) (fun s => ready s = true)
      ⟨scanEntry n,store n (some i)⟩ ⟨.exit (3*i+1),store n none⟩ (12*(n-1-i)+2) := by
  exact run_first (by omega)  (MarbleCore.RegisterALUWord.meter_runs (return_bank n n i h)) rfl

theorem arm_first (n i : Nat) (h : i < n) :
    FirstExit (advance (bank n)) (fun s => ready s = true)
      ⟨callerEntry i,store n none⟩ ⟨.exit (3*i+2),store n (some i)⟩ 6 := by
  exact run_first (by omega)  (MarbleCore.RegisterALUWord.meter_runs (arm_bank n n i h)) rfl

#print axioms arm_bank
#print axioms return_bank
#print axioms return_first
#print axioms arm_first
end MarbleCore.ReadMarker
