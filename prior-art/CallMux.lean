import CallMarker
import SerialRAMRouting

namespace MarbleCore.CallMux
open PriorArt Certificate Common HierarchicalReceipt ScopedHierarchy RippleSeries RippleMeter
open MarbleCore.CallMarker
open MarbleCore.SerialRAM12 (redirect redirectConfig renameExit)

theorem meter_redirect {c : Circuit} (f : Nat → Position) (n : Nat) (q : Config) (r : Result)
    (h : meter c n q = some r) :
    meter (redirect c f) n (redirectConfig f q) = some (liftResult (redirectConfig f) r) := by
  induction n generalizing q r with
  | zero =>
    simp [meter] at h
    subst r
    rfl
  | succ n ih =>
    rcases q with ⟨p,st⟩
    cases p with
    | exit e => simp [meter] at h
    | inlet i p =>
      cases k : advance c ⟨.inlet i p,st⟩ with
      | none => simp [meter,k,bind,Option.bind] at h
      | some u =>
        cases t : meter c n u with
        | none => simp [meter,k,t,bind,Option.bind] at h
        | some r' =>
          have eq : r = ⟨r'.finish,r'.ss+(if p = 0 then 1 else 0),r'.ls+(if p = 1 then 1 else 0)⟩ := by
            simpa [meter,k,t,bind,Option.bind,pure] using h.symm
          subst r
          have ks : advance (redirect c f) (redirectConfig f ⟨.inlet i p,st⟩) = some (redirectConfig f u) := by
            rw [← eventStep_project] at k
            cases z : eventStep c ⟨.inlet i p,st⟩ with
            | none => simp [z] at k
            | some x =>
              rcases x with ⟨e,v⟩
              simp [z] at k
              subst v
              rw [←eventStep_project,MarbleCore.SerialRAM12.event_redirect (f:=f) z]
              rfl
          have ep : (redirectConfig f ⟨.inlet i p,st⟩).pos = .inlet i p := rfl
          simp [meter,ep,ks,ih _ _ t,bind,Option.bind,pure,liftResult]

def writeOp (b : Bool) : RegisterCell.Operation := if b then .write1 else .write0

def request (n : Nat) (b : Bool) : Position :=
  shiftPos (4*n) (fun _ => .exit 0) (RegisterCell.entry (writeOp b))
def returnWire (n : Nat) (b : Bool) (e : Nat) : Position :=
  if e = 2+b.toNat then scanEntry n else .exit 0
def outerWire (n : Nat) (b : Bool) (e : Nat) : Position :=
  if e = 1 then request n b else .exit e

/-- Actual common physical register, no cloned storage. All arm outputs
are statically wired to its write input, common completion to marker scan.
The remaining external exit namespace is preserved explicitly. -/
def before (n : Nat) (b : Bool) := attach (bank n) RegisterCell.circuit (returnWire n b)
def circuit (n : Nat) (b : Bool) : Circuit :=
  ⟨(redirect (before n b) (outerWire n b)).sites,n+2⟩

theorem before_size (n : Nat) (b : Bool) : (before n b).sites.length = 4*n+16 := by
  simp [before,attach,bank,RegisterCell.circuit_size]
theorem size (n : Nat) (b : Bool) : (circuit n b).sites.length = 4*n+16 := by
  simpa [circuit,redirect] using before_size n b

theorem meter_same {a b : Circuit} (eq : a.sites=b.sites) (n : Nat) (s : Config) :
    meter a n s = meter b n s := by
  induction n generalizing s with
  | zero => rfl
  | succ n ih =>
    rcases s with ⟨p,st⟩
    cases p with
    | exit e => rfl
    | inlet i p =>
      have step : advance a ⟨.inlet i p,st⟩ = advance b ⟨.inlet i p,st⟩ := by simp [Certificate.advance,eq]
      simp [meter,step,ih]

def start (n i : Nat) (old : Bool) : Config := ⟨callerEntry i,store n none ++ RegisterCell.readyState old⟩
def finish (n i : Nat) (b : Bool) : Config := ⟨.exit (i+2),store n none ++ RegisterCell.readyState b⟩
def count (n i : Nat) (old b : Bool) : Nat :=
  6 + RegisterCell.visits old (writeOp b) + (8*(n-1-i)+2)
def half (n i : Nat) (old b : Bool) : Nat :=
  3 + RegisterCell.perKind old (writeOp b) + (4*(n-1-i)+1)
def armedEntry (n i : Nat) (old b : Bool) : Config :=
  ⟨request n b,store n (some i) ++ RegisterCell.readyState old⟩
def armedReturn (n i : Nat) (b : Bool) : Config :=
  ⟨scanEntry n,store n (some i) ++ RegisterCell.readyState b⟩

theorem local_write (old b : Bool) :
    meter RegisterCell.circuit (RegisterCell.visits old (writeOp b)) (RegisterCell.beginState old (writeOp b)) =
      some ⟨RegisterCell.finishState old (writeOp b),RegisterCell.perKind old (writeOp b),
        RegisterCell.perKind old (writeOp b)⟩ := by
  cases old <;> cases b <;> decide

theorem call_meter (n i : Nat) (old b : Bool) (h : i<n) :
    meter (circuit n b) (count n i old b) (start n i old) =
      some ⟨finish n i b,half n i old b,half n i old b⟩ := by
  let hi := bank n
  let lo := RegisterCell.circuit
  have arm := high_meter hi lo (returnWire n b) (RegisterCell.readyState old)
      6 _ _ (by simp [hi,bank]) (arm_bank n n i h)
  have arm' : meter (before n b) 6 (start n i old) =
      some ⟨⟨.exit 1,store n (some i) ++ RegisterCell.readyState old⟩,3,3⟩ := by
    simpa [hi,lo,before,bank,liftHigh,liftResult,start] using arm
  have ar := meter_redirect (outerWire n b) _ _ _ arm'
  have ar' : meter (circuit n b) 6 (start n i old) = some ⟨armedEntry n i old b,3,3⟩ := by
    rw [meter_same (show (circuit n b).sites=(redirect (before n b) (outerWire n b)).sites from rfl)]
    simpa [redirectConfig,renameExit,liftResult,start,callerEntry,outerWire,armedEntry] using ar
  have write := low_meter hi lo (returnWire n b) (store n (some i))
      (by simp [hi,bank]) (RegisterCell.visits old (writeOp b)) _ _ (local_write old b)
  have write' : meter (before n b) (RegisterCell.visits old (writeOp b)) (armedEntry n i old b) =
      some ⟨armedReturn n i b,RegisterCell.perKind old (writeOp b),RegisterCell.perKind old (writeOp b)⟩ := by
    cases b <;> cases n <;> cases old <;>
      simp [hi,lo,before,bank,liftLow,liftResult,armedEntry,armedReturn,request,shiftPos,writeOp,
        RegisterCell.beginState,RegisterCell.finishState,RegisterCell.entry,RegisterCell.entryMap,
        RegisterCell.opCode,RegisterCell.positionCode,RegisterCell.exitPort,RegisterCell.newBit,returnWire] at write ⊢ <;> exact write
  have wr := meter_redirect (outerWire n b) _ _ _ write'
  have wr' : meter (circuit n b) (RegisterCell.visits old (writeOp b)) (armedEntry n i old b) =
      some ⟨armedReturn n i b,RegisterCell.perKind old (writeOp b),RegisterCell.perKind old (writeOp b)⟩ := by
    rw [meter_same (show (circuit n b).sites=(redirect (before n b) (outerWire n b)).sites from rfl)]
    cases n with
    | zero => omega
    | succ n =>
      cases b <;> simpa [redirectConfig,renameExit,liftResult,armedEntry,armedReturn,request,scanEntry,
        shiftPos,writeOp,RegisterCell.entry,RegisterCell.entryMap,RegisterCell.opCode,RegisterCell.positionCode] using wr
  have ret := high_meter hi lo (returnWire n b) (RegisterCell.readyState b)
      (8*(n-1-i)+2) _ _ (by simp [hi,bank]) (return_bank n n i h)
  have ret' : meter (before n b) (8*(n-1-i)+2) (armedReturn n i b) =
      some ⟨finish n i b,4*(n-1-i)+1,4*(n-1-i)+1⟩ := by
    simpa [hi,lo,before,bank,liftHigh,liftResult,armedReturn,finish] using ret
  have rr := meter_redirect (outerWire n b) _ _ _ ret'
  have rr' : meter (circuit n b) (8*(n-1-i)+2) (armedReturn n i b) =
      some ⟨finish n i b,4*(n-1-i)+1,4*(n-1-i)+1⟩ := by
    rw [meter_same (show (circuit n b).sites=(redirect (before n b) (outerWire n b)).sites from rfl)]
    cases n with
    | zero => omega
    | succ n =>
      simpa [redirectConfig,renameExit,liftResult,armedReturn,scanEntry,finish,outerWire,
        show i+2≠1 by omega] using rr
  have first := meter_append _ _ _ _ _ _ ar' wr'
  exact meter_append _ _ _ _ _ _ first rr'

theorem call_first (n i : Nat) (old b : Bool) (h : i<n) :
    FirstExit (advance (circuit n b)) (fun s => ready s = true)
      (start n i old) (finish n i b) (count n i old b) :=
  run_first (by simp [count]; omega) (MarbleCore.RegisterALUWord.meter_runs (call_meter n i old b h)) rfl

#print axioms meter_redirect
#print axioms call_meter
#print axioms call_first
end MarbleCore.CallMux
