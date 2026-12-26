import FullImportInitialization

/-! Small exact TreeRAM interface: one retained address bit, two 2-bit
words. Read returns the selected word as one of four cut outlets; xor
one addressed bit is a real in-place write. Toggle address synchronizes
its replicas. There is no host read or global-state routing decision.

Each 6-site reader is the exact S/L pair plus two entry duplication
stages from the existing CPU builder. Three address readers distinguish
the three operations. Each word has one low-bit reader and two high-bit
readers (one per observed low-bit branch); writes visit both copies.
This is a small constructive specimen, not an optimal room count or a
general O(k+w) RAM construction. -/
namespace PriorArt.TreeRAM12
open Certificate HierarchicalReceipt Common
open OneBarrelReceiptAdapter

def readPort (r : Nat) : Position := .inlet (6*r+1) 1
def writePort (r : Nat) : Position := .inlet (6*r+4) 1
def room (r j p : Nat) : Position := .inlet (6*r+j) p

/-- Literal six-row graph, identical to one reader in sl-network.mjs.
The three output channels are physical paths; no bit is returned by
host inspection. The write port toggles the pair exactly once. -/
def reader (r : Nat) (zero one written : Position) : List Site :=
  [⟨ScopedHierarchy.sl,[room r 2 1,room r 0 1,room r 1 0]⟩,
   ⟨ScopedHierarchy.sl,[room r 3 1,room r 3 1,room r 0 0]⟩,
   ⟨ScopedHierarchy.sl,[zero,room r 2 1,room r 3 0]⟩,
   ⟨ScopedHierarchy.sl,[room r 5 1,room r 0 1,room r 2 0]⟩,
   ⟨ScopedHierarchy.sl,[written,room r 4 1,room r 5 0]⟩,
   ⟨ScopedHierarchy.sl,[one,room r 0 1,room r 4 0]⟩]

/-- The externally observed four read exits are little-endian word values;
exit 4 is completion of a write or address toggle. -/
def selectedWordReaders (base : Nat) : List Site :=
  reader base (readPort (base+1)) (readPort (base+2)) (.exit 4) ++
  reader (base+1) (.exit 0) (.exit 2) (writePort (base+2)) ++
  reader (base+2) (.exit 1) (.exit 3) (.exit 4)

def circuit : Circuit := ⟨
  reader 0 (readPort 3) (readPort 6) (writePort 1) ++
  reader 1 (writePort 3) (writePort 6) (writePort 2) ++
  reader 2 (writePort 4) (writePort 7) (.exit 4) ++
  selectedWordReaders 3 ++ selectedWordReaders 6, 5⟩

def checkCircuit : Bool := FlatImport.validSL circuit
theorem circuit_valid : checkCircuit = true := by decide

def readEntry : Position := readPort 0
def toggleLowEntry : Position := readPort 1
def toggleHighEntry : Position := readPort 2
def toggleAddressEntry : Position := writePort 0

def selector (a : Fin 2) (x y : Fin 4) : Fin 4 :=
  if a.val = 0 then x else y

/-- Reader data pair and four phase flags, in exact site order.
All flags are initially 1 independent of both stored words. -/
def readerBits (b : Nat) : List Nat := [b,b,1,1,1,1]
def wordBits (v : Fin 4) : List Nat :=
  readerBits (v.val % 2) ++ readerBits (v.val / 2) ++ readerBits (v.val / 2)
def retained (a : Fin 2) (x y : Fin 4) : List Nat :=
  readerBits a.val ++ readerBits a.val ++ readerBits a.val ++ wordBits x ++ wordBits y

def config (p : Position) (a : Fin 2) (x y : Fin 4) : Config :=
  ⟨p,retained a x y⟩

def xorLow (v : Fin 4) : Fin 4 :=
  ⟨if v.val % 2 = 0 then v.val+1 else v.val-1,by have := v.isLt; split <;> omega⟩
def xorHigh (v : Fin 4) : Fin 4 :=
  ⟨if v.val < 2 then v.val+2 else v.val-2,by have := v.isLt; split <;> omega⟩
def oppositeAddress (a : Fin 2) : Fin 2 := ⟨1-a.val,by omega⟩

/-- Generate a literal primitive trace from the graph, not from the
expected output or operation specification. -/
def trace (c : Circuit) : Nat → Config → Option (List Event × Config)
  | 0,s => if ready s then some ([],s) else none
  | fuel+1,s => if ready s then some ([],s) else do
      let (e,t) ← eventStep c s
      let (es,f) ← trace c fuel t
      return (e::es,f)

/-- The observer checks the actual first-exit receipt and complete
retained state, including every replica, phase flag and unrelated leaf. -/
def certify (c : Circuit) (s f : Config) : Bool :=
  match trace c 200 s with
  | none => false
  | some (es,z) =>
    decide (z = f) && decide (nextBoundaryReplay c ready es s = some f)

theorem certify_sound {c : Circuit} {s f : Config}
    (h : certify c s f = true) :
    ∃ es, replay c es s = some f ∧
      FirstExit (advance c) (fun z => ready z = true) s f es.length := by
  unfold certify at h
  cases ht : trace c 200 s with
  | none => simp [ht] at h
  | some p =>
    rcases p with ⟨es,z⟩
    simp [ht] at h
    exact ⟨es,nextBoundary_sound h.2⟩

def readExpected (a : Fin 2) (x y : Fin 4) : Config :=
  config (.exit (selector a x y).val) a x y

def lowExpected (a : Fin 2) (x y : Fin 4) : Config :=
  config (.exit 4) a (if a.val = 0 then xorLow x else x)
    (if a.val = 1 then xorLow y else y)

def highExpected (a : Fin 2) (x y : Fin 4) : Config :=
  config (.exit 4) a (if a.val = 0 then xorHigh x else x)
    (if a.val = 1 then xorHigh y else y)

def addressExpected (a : Fin 2) (x y : Fin 4) : Config :=
  config (.exit 4) (oppositeAddress a) x y

set_option maxRecDepth 10000 in
theorem reads_checked :
    ∀ (a : Fin 2) (x y : Fin 4),
      certify circuit (config readEntry a x y) (readExpected a x y) = true := by decide

set_option maxRecDepth 10000 in
theorem low_checked :
    ∀ (a : Fin 2) (x y : Fin 4),
      certify circuit (config toggleLowEntry a x y) (lowExpected a x y) = true := by decide

set_option maxRecDepth 10000 in
theorem high_checked :
    ∀ (a : Fin 2) (x y : Fin 4),
      certify circuit (config toggleHighEntry a x y) (highExpected a x y) = true := by decide

set_option maxRecDepth 10000 in
theorem address_checked :
    ∀ (a : Fin 2) (x y : Fin 4),
      certify circuit (config toggleAddressEntry a x y) (addressExpected a x y) = true := by decide

/-- Read leaves *every* retained physical bit identical (including the
caller-independent ready flags), and first exits at the real word outlet. -/
theorem read_honest (a : Fin 2) (x y : Fin 4) :
    ∃ es, replay circuit es (config readEntry a x y) = some (readExpected a x y) ∧
      FirstExit (advance circuit) (fun z => ready z = true)
        (config readEntry a x y) (readExpected a x y) es.length :=
  certify_sound (reads_checked a x y)

theorem low_honest (a : Fin 2) (x y : Fin 4) :
    ∃ es, replay circuit es (config toggleLowEntry a x y) = some (lowExpected a x y) ∧
      FirstExit (advance circuit) (fun z => ready z = true)
        (config toggleLowEntry a x y) (lowExpected a x y) es.length :=
  certify_sound (low_checked a x y)

theorem high_honest (a : Fin 2) (x y : Fin 4) :
    ∃ es, replay circuit es (config toggleHighEntry a x y) = some (highExpected a x y) ∧
      FirstExit (advance circuit) (fun z => ready z = true)
        (config toggleHighEntry a x y) (highExpected a x y) es.length :=
  certify_sound (high_checked a x y)

theorem address_honest (a : Fin 2) (x y : Fin 4) :
    ∃ es, replay circuit es (config toggleAddressEntry a x y) = some (addressExpected a x y) ∧
      FirstExit (advance circuit) (fun z => ready z = true)
        (config toggleAddressEntry a x y) (addressExpected a x y) es.length :=
  certify_sound (address_checked a x y)

#print axioms read_honest
#print axioms low_honest
#print axioms high_honest
#print axioms address_honest
end PriorArt.TreeRAM12
