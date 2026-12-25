import RegisterALUWord

/-! Static one-output caller bank. A marked caller occupies a literal S/L
pair; blind set and skipped-marker restoration use a second auxiliary pair.
No runtime caller index steers the marble. -/
namespace MarbleCore.CallMarker
open PriorArt Certificate Common HierarchicalReceipt ScopedHierarchy RippleSeries RippleMeter

def marker : Circuit :=
  ⟨[⟨sl,[.inlet 2 1,.exit 0,.inlet 1 0]⟩,
     ⟨sl,[.inlet 3 1,.inlet 3 1,.inlet 0 0]⟩,
     ⟨sl,[.exit 2,.inlet 2 1,.inlet 3 0]⟩,
     ⟨sl,[.exit 1,.inlet 0 1,.inlet 2 0]⟩],3⟩
def state (b : Bool) : List Nat := [b.toNat,b.toNat,1,1]
def arm : Position := .inlet 0 1
def scan : Position := .inlet 1 1

theorem size : marker.sites.length = 4 := by decide
theorem marker_valid : FlatImport.validSL marker = true := by decide
theorem arm_meter : meter marker 6 ⟨arm,state false⟩ = some ⟨⟨.exit 1,state true⟩,3,3⟩ := by decide
theorem skip_meter : meter marker 8 ⟨scan,state false⟩ = some ⟨⟨.exit 2,state false⟩,4,4⟩ := by decide
theorem hit_meter : meter marker 2 ⟨scan,state true⟩ = some ⟨⟨.exit 0,state false⟩,1,1⟩ := by decide

def scanEntry : Nat → Position
  | 0 => .exit 0
  | n+1 => .inlet (4*n+1) 1
def callerEntry (i : Nat) : Position := .inlet (4*i) 1
def connect (_total i : Nat) : Nat → Position
  | 0 => .exit (i+2)
  | 1 => .exit 1
  | _ => scanEntry i

/-- Fault exit 0; common callee request 1; caller returns i+2.
Actual scan chain goes from newest marker to oldest; physical indices
increase independently of scanning order. -/
def bankAux (total : Nat) : Nat → Circuit
  | 0 => ⟨[],total+2⟩
  | n+1 => attach (bankAux total n) marker (connect total n)
def bank (n : Nat) := bankAux n n
def store : Nat → Option Nat → List Nat
  | 0,_ => []
  | n+1,i => store n i ++ state (i == some n)

@[simp] theorem bank_length (total n : Nat) : (bankAux total n).sites.length = 4*n := by
  induction n with
  | zero => rfl
  | succ n ih => simp [bankAux,attach,size,ih]; omega
@[simp] theorem store_length (n : Nat) (i : Option Nat) : (store n i).length = 4*n := by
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
      some ⟨⟨.exit 1,store n (some i)⟩,3,3⟩ := by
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
    meter (bankAux total n) (8*(n-1-i)+2) ⟨scanEntry n,store n (some i)⟩ =
      some ⟨⟨.exit (i+2),store n none⟩,4*(n-1-i)+1,4*(n-1-i)+1⟩ := by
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
      have low := low_meter hi marker (connect total n) (store n (some i)) len 8 _ _ skip_meter
      have low' : meter (bankAux total (n+1)) 8 ⟨scanEntry (n+1),store (n+1) (some i)⟩ =
          some ⟨⟨scanEntry n,store n (some i) ++ state false⟩,4,4⟩ := by
        simpa [bankAux,hi,liftResult,liftLow,shiftPos,scanEntry,scan,connect,store,show (i == n) = false from by simp [eq]] using low
      have high := high_meter hi marker (connect total n) (state false)
        (8*(n-1-i)+2) _ _ len (ih ilt)
      have high' : meter (bankAux total (n+1)) (8*(n-1-i)+2)
          ⟨scanEntry n,store n (some i) ++ state false⟩ =
          some ⟨⟨.exit (i+2),store (n+1) none⟩,4*(n-1-i)+1,4*(n-1-i)+1⟩ := by
        simpa [bankAux,hi,liftResult,liftHigh,store] using high
      have result := meter_append _ _ _ _ _ _ low' high'
      have k : 8+ (8*(n-1-i)+2) = 8*(n+1-1-i)+2 := by omega
      have a : 4+(4*(n-1-i)+1) = 4*(n+1-1-i)+1 := by omega
      simpa only [k,a] using result

/-- Standalone first-exit guarantee; split at explicit callee request.
The bank is not an abstract caller stack: its marker sites are conserved. -/
theorem return_first (n i : Nat) (h : i < n) :
    FirstExit (advance (bank n)) (fun s => ready s = true)
      ⟨scanEntry n,store n (some i)⟩ ⟨.exit (i+2),store n none⟩ (8*(n-1-i)+2) := by
  exact run_first (by omega)  (MarbleCore.RegisterALUWord.meter_runs (return_bank n n i h)) rfl

theorem arm_first (n i : Nat) (h : i < n) :
    FirstExit (advance (bank n)) (fun s => ready s = true)
      ⟨callerEntry i,store n none⟩ ⟨.exit 1,store n (some i)⟩ 6 := by
  exact run_first (by omega)  (MarbleCore.RegisterALUWord.meter_runs (arm_bank n n i h)) rfl

#print axioms arm_bank
#print axioms return_bank
#print axioms return_first
#print axioms arm_first
end MarbleCore.CallMarker
