import ReadMarker
import CallMuxTyped

namespace MarbleCore.ReadMux
open PriorArt Certificate Common HierarchicalReceipt ScopedHierarchy RippleSeries RippleMeter
open MarbleCore.ReadMarker
open MarbleCore.SerialRAM12 (redirect redirectConfig renameExit)
open MarbleCore.CallMux (meter_redirect meter_same)

def offset (n : Nat) := 3*n+1
def out1 (n e : Nat) : Position := .exit (offset n+e)
def bankPair (n : Nat) := attach (bank n) (bank n) (out1 n)
def bankPos (n : Nat) (side : Bool) (p : Position) :=
  if side then shiftPos (6*n) (out1 n) p else p
def request (n : Nat) : Position := shiftPos (12*n) (fun _ => .exit 0) (RegisterCell.entry .read)
def returnWire (n : Nat) (e : Nat) : Position :=
  if e<2 then bankPos n (e==1) (scanEntry n) else .exit 0
def before (n : Nat) := attach (bankPair n) RegisterCell.circuit (returnWire n)

def callerOut (i : Nat) (b : Bool) : Position := .exit (2*i+1+b.toNat)
def decodeBank (n e : Nat) (side : Bool) : Position :=
  let j := (e-1)/3
  match (e-1)%3 with
  | 0 => bankPos n (!side) (clearEntry j)
  | 1 => if side then request n else bankPos n true (callerEntry j)
  | _ => callerOut j (!side)

def outerWire (n e : Nat) : Position :=
  if e=0 ∨ e=offset n then .exit 0
  else if e<offset n then decodeBank n e false
  else decodeBank n (e-offset n) true

/-- One actual register and two actual marker banks. All calls use the
same read entry; result rail selects one bank and clears its twin. -/
def circuit (n : Nat) : Circuit := ⟨(redirect (before n) (outerWire n)).sites,2*n+1⟩

theorem first_bank_size (n : Nat) : (bank n).sites.length=6*n := bank_length n n
theorem pair_size (n : Nat) : (bankPair n).sites.length=12*n := by simp [bankPair,attach,first_bank_size]; omega
theorem before_size (n : Nat) : (before n).sites.length=12*n+16 := by simp [before,attach,pair_size,RegisterCell.circuit_size]
theorem size (n : Nat) : (circuit n).sites.length=12*n+16 := by simpa [circuit,redirect] using before_size n

theorem decode_hit (n i : Nat) (h : i<n) (side : Bool) :
    outerWire n (if side then offset n+(3*i+1) else 3*i+1) =
      bankPos n (!side) (clearEntry i) := by
  have z : 3*i+1≠3*n+1 := by omega
  have lt : 3*i+1<3*n+1 := by omega
  have ge : ¬(3*n+1+(3*i+1)<3*n+1) := by omega
  cases side <;> simp [outerWire,offset,decodeBank,lt,ge,
      show 3*n+1+(3*i+1)-(3*n+1)=3*i+1 by omega] <;> congr <;> omega

theorem decode_arm (n i : Nat) (h : i<n) (side : Bool) :
    outerWire n (if side then offset n+(3*i+2) else 3*i+2) =
      if side then request n else bankPos n true (callerEntry i) := by
  have z : 3*i+2≠3*n+1 := by omega
  have lt : 3*i+2<3*n+1 := by omega
  have ge : ¬(3*n+1+(3*i+2)<3*n+1) := by omega
  cases side <;> simp [outerWire,offset,decodeBank,z,lt,ge,
      show 3*n+1+(3*i+2)-(3*n+1)=3*i+2 by omega] <;> congr <;> omega

theorem decode_clear (n i : Nat) (h : i<n) (side : Bool) :
    outerWire n (if side then offset n+(3*i+3) else 3*i+3) =
      callerOut i (!side) := by
  have z : 3*i+3≠3*n+1 := by omega
  have lt : 3*i+3<3*n+1 := by omega
  have ge : ¬(3*n+1+(3*i+3)<3*n+1) := by omega
  cases side <;> simp [outerWire,offset,decodeBank,z,lt,ge,
      show 3*n+1+(3*i+3)-(3*n+1)=3*i+3 by omega] <;> congr <;> omega

def cfg (n : Nat) (p : Position) (x y : Option Nat) (b : Bool) : Config :=
  ⟨p,store n x ++ store n y ++ RegisterCell.readyState b⟩
def tag (n : Nat) (side : Bool) (e : Nat) : Position :=
  .exit (if side then offset n+e else e)

/-- Generic framed execution of the actual first or second marker bank,
before the global exit rewiring. All other storage explicitly retained. -/
theorem bank_meter (n : Nat) (side : Bool) (p : Position) (x x' y : Option Nat)
    (b : Bool) (k e ns nl : Nat)
    (h : meter (bank n) k ⟨p,store n x⟩ = some ⟨⟨.exit e,store n x'⟩,ns,nl⟩) :
    meter (before n) k
      (cfg n (bankPos n side p) (if side then y else x) (if side then x else y) b) =
      some ⟨cfg n (tag n side e) (if side then y else x') (if side then x' else y) b,ns,nl⟩ := by
  let hi := bank n
  have len : (store n y).length=hi.sites.length := by simp [hi,first_bank_size]
  have lenx : (store n x).length=hi.sites.length := by simp [hi,first_bank_size]
  cases side with
  | false =>
    have q := high_meter hi hi (out1 n) (store n y) k _ _ lenx h
    have z := high_meter (bankPair n) RegisterCell.circuit (returnWire n)
      (RegisterCell.readyState b) k _ _ (by simp [pair_size,liftHigh]; omega) q
    simpa [cfg,bankPos,tag,bankPair,before,hi,liftHigh,liftResult] using z
  | true =>
    have q := low_meter hi hi (out1 n) (store n y) len k _ _ h
    have z := high_meter (bankPair n) RegisterCell.circuit (returnWire n)
      (RegisterCell.readyState b) k _ _ (by simp [pair_size,liftLow]; omega) q
    simpa [cfg,bankPos,tag,bankPair,before,hi,liftHigh,liftLow,liftResult,out1,first_bank_size,shiftPos] using z

theorem bank_redirect (n : Nat) (side : Bool) (p dst : Position) (x x' y : Option Nat)
    (b : Bool) (k e ns nl : Nat)
    (h : meter (bank n) k ⟨p,store n x⟩ = some ⟨⟨.exit e,store n x'⟩,ns,nl⟩)
    (input : ∃ i j, p = .inlet i j)
    (dest : outerWire n (if side then offset n+e else e)=dst) :
    meter (circuit n) k
      (cfg n (bankPos n side p) (if side then y else x) (if side then x else y) b) =
      some ⟨cfg n dst (if side then y else x') (if side then x' else y) b,ns,nl⟩ := by
  have z := meter_redirect (outerWire n) _ _ _ (bank_meter n side p x x' y b k e ns nl h)
  rw [meter_same (show (circuit n).sites=(redirect (before n) (outerWire n)).sites from rfl)]
  obtain ⟨i,j,rfl⟩ := input
  cases side <;> simp at dest <;> simpa [cfg,bankPos,shiftPos,tag,redirectConfig,renameExit,liftResult,dest] using z

theorem local_read (b : Bool) :
    meter RegisterCell.circuit 12 (RegisterCell.beginState b .read) =
      some ⟨RegisterCell.finishState b .read,6,6⟩ := by cases b <;> decide

theorem read_segment (n i : Nat) (b : Bool) (h : i<n) :
    meter (circuit n) 12 (cfg n (request n) (some i) (some i) b) =
      some ⟨cfg n (bankPos n b (scanEntry n)) (some i) (some i) b,6,6⟩ := by
  have z := low_meter (bankPair n) RegisterCell.circuit (returnWire n)
    (store n (some i) ++ store n (some i)) (by simp [pair_size]; omega) 12 _ _ (local_read b)
  have z' : meter (before n) 12 (cfg n (request n) (some i) (some i) b) =
      some ⟨cfg n (bankPos n b (scanEntry n)) (some i) (some i) b,6,6⟩ := by
    cases b <;> simpa [cfg,before,liftLow,liftResult,request,pair_size,shiftPos,
      RegisterCell.beginState,RegisterCell.finishState,RegisterCell.entry,RegisterCell.entryMap,
      RegisterCell.opCode,RegisterCell.positionCode,RegisterCell.exitPort,RegisterCell.newBit,returnWire] using z
  have zz := meter_redirect (outerWire n) _ _ _ z'
  rw [meter_same (show (circuit n).sites=(redirect (before n) (outerWire n)).sites from rfl)]
  cases n with
  | zero => omega
  | succ n => cases b <;> simpa [cfg,request,shiftPos,RegisterCell.entry,RegisterCell.entryMap,RegisterCell.opCode,
      RegisterCell.positionCode,bankPos,scanEntry,redirectConfig,renameExit,liftResult] using zz

def count (n i : Nat) := 36 + 12*(n-1-i)
def half (n i : Nat) := 18 + 6*(n-1-i)
def start (n i : Nat) (b : Bool) := cfg n (callerEntry i) none none b
def finish (n i : Nat) (b : Bool) := cfg n (callerOut i b) none none b

theorem call_meter (n i : Nat) (b : Bool) (h : i<n) :
    meter (circuit n) (count n i) (start n i b) = some ⟨finish n i b,half n i,half n i⟩ := by
  have a := bank_redirect n false (callerEntry i) _ none (some i) none b 6 (3*i+2) 3 3
    (arm_bank n n i h) ⟨_,_,rfl⟩ (decode_arm n i h false)
  have a' := bank_redirect n true (callerEntry i) _ none (some i) (some i) b 6 (3*i+2) 3 3
    (arm_bank n n i h) ⟨_,_,rfl⟩ (decode_arm n i h true)
  have r := read_segment n i b h
  have inp : ∃ j p, scanEntry n = .inlet j p := by cases n <;> first | omega | exact ⟨_,_,rfl⟩
  have s := bank_redirect n b (scanEntry n) _ (some i) none (some i) b
    (12*(n-1-i)+2) (3*i+1) (6*(n-1-i)+1) (6*(n-1-i)+1)
    (return_bank n n i h) inp (decode_hit n i h b)
  have c := bank_redirect n (!b) (clearEntry i) _ (some i) none none b
    10 (3*i+3) 5 5 (clear_bank n n i h) ⟨_,_,rfl⟩ (decode_clear n i h (!b))
  cases b <;>
    first
    | exact meter_append _ _ _ _ _ _ a a'
    | skip
  all_goals
    have aa := meter_append _ _ _ _ _ _ a a'
    have aar := meter_append _ _ _ _ _ _ aa r
    have aars := meter_append _ _ _ _ _ _ aar s
    have result := meter_append _ _ _ _ _ _ aars c
    have cnt : 6+6+12+(12*(n-1-i)+2)+10=count n i := by simp [count]; omega
    have halfEq : 3+3+6+(6*(n-1-i)+1)+5=half n i := by simp [half]; omega
    simpa [cnt,halfEq,start,finish,bankPos] using result

theorem call_first (n i : Nat) (b : Bool) (h : i<n) :
    FirstExit (advance (circuit n)) (fun s => ready s = true)
      (start n i b) (finish n i b) (count n i) :=
  run_first (by simp [count]; omega) (MarbleCore.RegisterALUWord.meter_runs (call_meter n i b h)) rfl

#print axioms call_meter
#print axioms call_first
end MarbleCore.ReadMux
