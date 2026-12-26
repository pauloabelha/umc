import CanonicalRAMCommand
import Marbly8CanonicalSTORE
import Marbly8StaticFactors

set_option maxRecDepth 4096
namespace MarbleCore.RAMControlPath
open Lean PriorArt Certificate FullImportCheck RippleMeter
open MarbleCore.Marbly8Checked MarbleCore.Marbly8Canonical MarbleCore.Marbly8RAMProjection
open MarbleCore.RAMRegions MarbleCore.CallerBody MarbleCore.ROMPath MarbleCore.ROMReader
open MarbleCore.Marbly8JNZ MarbleCore.Marbly8Fetch MarbleCore.Dispatcher MarbleCore.QuietSegment
open MarbleCore.Marbly8Uniform

structure Stage where
  reader : Reader
  caller : Nat
  deriving FromJson
structure Path where
  pc : Nat
  op : Nat
  arg : Nat
  start : Int
  stages : List Stage
  finalCaller : Nat
  deriving FromJson

def commandIndex (op : Nat) : Nat := if op=10 then 0 else 1
def setterIndex (k : Nat) (v : Bool) : Nat := 2+2*(3-k)+v.toNat
def callIn (g : Group) (j : Nat) : Certificate.Position := CheckedRegion.shifted (oneBase g) (oneOut g) (CallMarker.callerEntry j)
def callOut (g : Group) (j : Nat) : Certificate.Position := oneOut g (j+2)
def stageGroup (gs : Array Group) (k : Nat) (r : Reader) : Group := CommandStatic.group gs (setterIndex k r.bit)
def stageCheck (d : Compact) (l : Layout) (gs : Array Group) (pc a k : Nat) (start : Certificate.Position) (x : Stage) : Bool :=
  k<4 && x.reader.bit==(bit a k==1) &&
  l.rom.any (fun r=>r.pc==pc && r.field=="arg" && r.k==k && r.site==x.reader.base) &&
  decide (start=entryAt x.reader.base) &&
  x.caller<(stageGroup gs k x.reader).callers.size &&
  pathCheck d (callIn (stageGroup gs k x.reader) x.caller) false [x.reader]
def stagesCheck (d : Compact) (l : Layout) (gs : Array Group) (pc a k : Nat) (start finish : Certificate.Position) : List Stage → Bool
  | [] => decide (start=finish)
  | x::xs => stageCheck d l gs pc a k start x &&
      stagesCheck d l gs pc a (k+1) (callOut (stageGroup gs k x.reader) x.caller) finish xs

def pathCheckStatic (d : Compact) (l : Layout) (gs : Array Group) (p : Path) : Bool :=
  p.pc<16 && (p.op==10 || p.op==11) && p.arg<16 && p.stages.length==4 &&
  p.finalCaller<(CommandStatic.group gs (commandIndex p.op)).callers.size &&
  decide (callOut (CommandStatic.group gs (commandIndex p.op)) p.finalCaller=fallthrough d p.pc) &&
  stagesCheck d l gs p.pc p.arg 0 (rawPosition p.start)
    (callIn (CommandStatic.group gs (commandIndex p.op)) p.finalCaller) p.stages

def pathTableCheck (d : Compact) (l : Layout) (gs : Array Group) (a : ControlArtifact) (ps : List Path) : Bool :=
  indexedCheck ps 512 (fun i p => p.pc==i/32 && p.op==10+(i/16)%2 && p.arg==i%16 &&
    (match a.fetch[16*p.pc+p.op]? with
     | none => false
     | some f => f.target==p.start) && pathCheckStatic d l gs p)

/-- Four physical setters are applied least significant bit first. -/
def setStep (addr arg k : Nat) : Nat := SerialRAMGenerator.setAddress shape addr (3-k) (bit arg k==1)
def addressFold (addr arg k n : Nat) : Nat := match n with
  | 0 => addr
  | n+1 => addressFold (setStep addr arg k) arg (k+1) n

theorem addressFold_correct (addr arg : Nat) (ha : addr<16) (hb : arg<16) : addressFold addr arg 0 4=arg := by
  have finite : ∀ a b : Fin 16, addressFold a.val b.val 0 4=b.val := by decide +kernel
  exact finite ⟨addr,ha⟩ ⟨arg,hb⟩

theorem setStep_bound (addr arg k : Nat) (ha : addr<16) (hk : k<4) : setStep addr arg k<16 := by
  exact SerialRAMGenerator.address_bound shape addr (3-k) (bit arg k==1) ha (by change 3-k<4; omega)

/-- A selected immutable ROM reader is non-mutating at every completed call.
Its bit comes from the canonical source, not from the path certificate alone. -/
theorem stage_reader {d : Compact} {l : Layout} {gs : Array Group} {pc a k : Nat} {start : Certificate.Position} {x : Stage}
    (h : stageCheck d l gs pc a k start x=true) (can : checkCanonical d l=true) (rom : Array Word) (s : State)
    (arg : a=rom[pc]!.arg%16) :
    Segment d ⟨start,(canonical l rom s).toList⟩ 8
      ⟨⟨callIn (stageGroup gs k x.reader) x.caller,(canonical l rom s).toList⟩,4,4⟩ := by
  simp only [stageCheck,Bool.and_eq_true,decide_eq_true_eq,beq_iff_eq] at h
  have klt : k<4 := h.1.1.1.1.1
  have val := h.1.1.1.1.2
  have reader := h.1.1.1.2
  have entry := h.1.1.2
  have rd : readyPath (canonical l rom s).toList [x.reader] := by
    simp only [readyPath,and_true]
    rw [val,arg,bit_mod16 _ _ klt]
    exact arg_reader_ready can reader rom s
  have seg := decode_path_body h.2 (canonical_length can rom s) rd
  simpa [pathStart,←entry] using seg


open MarbleCore.WordReady MarbleCore.RAMDecoderBody MarbleCore.CanonicalRAMCommand

structure StaticReady (d : Compact) (l : Layout) (q : Projection) (gs : Array Group) : Prop where
  all : allRegions d l q gs=true
  writeLinks : BWriteCall.linkCheck d gs=true
  loadLinks : LoadBitBody.linkCheck d l q gs=true
  readLinks : BReadCall.linkCheck d gs=true
  storeLinks : StoreBitBody.linkCheck l q gs=true
  separate : separateCheck l gs=true
  command : CommandStatic.check d l q gs=true
  pcArea : RAMQuiet.pcAreaCheck d=true
  commandMarkers : commandMarkerCheck l gs=true
  ramCells : ramCellsCheck l=true
  digits : digitsCheck l=true
  markers : markerChecks l gs=true
  aluOwn : aluOwnCheck l=true
  ramOwn : ramOwnCheck l=true
  addrOwn : addressOwnCheck l=true
  addrLen : l.addressBitSites.size=360
  base : 2912≤l.ramBase

def staticReadyCheck (d : Compact) (l : Layout) (q : Projection) (gs : Array Group) : Bool :=
  allRegions d l q gs && BWriteCall.linkCheck d gs && LoadBitBody.linkCheck d l q gs &&
  BReadCall.linkCheck d gs && StoreBitBody.linkCheck l q gs && separateCheck l gs &&
  CommandStatic.check d l q gs && RAMQuiet.pcAreaCheck d && commandMarkerCheck l gs &&
  ramCellsCheck l && digitsCheck l && markerChecks l gs && aluOwnCheck l && ramOwnCheck l &&
  addressOwnCheck l && l.addressBitSites.size==360 && 2912≤l.ramBase

theorem staticReady_sound {d : Compact} {l : Layout} {q : Projection} {gs : Array Group}
    (h : staticReadyCheck d l q gs=true) : StaticReady d l q gs := by
  simp only [staticReadyCheck,Bool.and_eq_true,beq_iff_eq,decide_eq_true_eq] at h
  exact ⟨h.1.1.1.1.1.1.1.1.1.1.1.1.1.1.1.1,h.1.1.1.1.1.1.1.1.1.1.1.1.1.1.1.2,h.1.1.1.1.1.1.1.1.1.1.1.1.1.1.2,h.1.1.1.1.1.1.1.1.1.1.1.1.1.2,h.1.1.1.1.1.1.1.1.1.1.1.1.2,h.1.1.1.1.1.1.1.1.1.1.1.2,h.1.1.1.1.1.1.1.1.1.1.2,h.1.1.1.1.1.1.1.1.1.2,h.1.1.1.1.1.1.1.1.2,h.1.1.1.1.1.1.1.2,h.1.1.1.1.1.1.2,h.1.1.1.1.1.2,h.1.1.1.1.2,h.1.1.1.2,h.1.1.2,h.1.2,h.2⟩

/-- Each stage first reads a real ROM cell, then writes exactly one digit
through the actual selected caller bank, including its restoring return. -/
theorem stage_segment {d : Compact} {l : Layout} {q : Projection} {gs : Array Group}
    (ready : StaticReady d l q gs) (can : checkCanonical d l=true)
    {pc a k : Nat} {start : Certificate.Position} {x : Stage}
    (h : stageCheck d l gs pc a k start x=true) (rom : Array Word) (s : State)
    (arg : a=rom[pc]!.arg%16) :
    ∃ half, Segment d ⟨start,(canonical l rom s).toList⟩ (half+half)
      ⟨⟨callOut (stageGroup gs k x.reader) x.caller,
        (canonical l rom {s with addr:=setStep s.addr a k}).toList⟩,half,half⟩ := by
  have rd := stage_reader h can rom s arg
  simp only [stageCheck,Bool.and_eq_true,decide_eq_true_eq,beq_iff_eq] at h
  have klt : k<4 := h.1.1.1.1.1
  have val := h.1.1.1.1.2
  have hj := h.1.2
  have set := set_command ready.all ready.command ready.pcArea ready.commandMarkers ready.ramCells
    ready.addrOwn ready.addrLen rom s (3-k) (by omega) x.reader.bit x.caller hj
  obtain ⟨half,seg⟩ := set
  change Segment d ⟨callIn (stageGroup gs k x.reader) x.caller,(canonical l rom s).toList⟩ _ _ at seg
  have concat := seg_append rd seg
  refine ⟨4+half,?_⟩
  have cost : 8+(half+half)=(4+half)+(4+half) := by omega
  rw [cost] at concat
  simpa only [stageGroup,setterIndex,callOut,setStep,val] using concat

/-- Fold an arbitrary finite sequence of setter stages. The only effects
are the actual selected address digits; all other data survives unchanged. -/
theorem stages_segment {d : Compact} {l : Layout} {q : Projection} {gs : Array Group}
    (ready : StaticReady d l q gs) (can : checkCanonical d l=true)
    {pc a k : Nat} {start finish : Certificate.Position} {xs : List Stage}
    (h : stagesCheck d l gs pc a k start finish xs=true) (rom : Array Word) (s : State)
    (arg : a=rom[pc]!.arg%16) :
    ∃ half, Segment d ⟨start,(canonical l rom s).toList⟩ (half+half)
      ⟨⟨finish,(canonical l rom {s with addr:=addressFold s.addr a k xs.length}).toList⟩,half,half⟩ := by
  induction xs generalizing s k start with
  | nil =>
    simp only [stagesCheck,decide_eq_true_eq] at h
    subst finish
    exact ⟨0,⟨by cases s <;> rfl,by intro j hj; omega⟩⟩
  | cons x xs ih =>
    simp only [stagesCheck,Bool.and_eq_true] at h
    obtain ⟨half₁,u⟩ := stage_segment ready can h.1 rom s arg
    obtain ⟨half₂,v⟩ := ih h.2 {s with addr:=setStep s.addr a k}
    have cat := seg_append u v
    have cost : half₁+half₁+(half₂+half₂)=(half₁+half₂)+(half₁+half₂) := by omega
    rw [cost] at cat
    exact ⟨half₁+half₂,by simpa only [List.length_cons,addressFold] using cat⟩

#print axioms addressFold_correct
#print axioms stage_reader
#print axioms stages_segment
end MarbleCore.RAMControlPath
