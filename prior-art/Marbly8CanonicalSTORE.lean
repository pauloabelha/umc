import Marbly8CanonicalCommand
namespace MarbleCore.CanonicalRAMCommand
open PriorArt Certificate FullImportCheck RippleMeter
open MarbleCore.Marbly8Checked MarbleCore.Marbly8RAMProjection MarbleCore.RAMRegions
open MarbleCore.RAMDecoderBody MarbleCore.WordReady MarbleCore.CallerBody MarbleCore.CommandBody
open MarbleCore.SerialRAMGenerator MarbleCore.QuietSegment MarbleCore.Marbly8Canonical

/-- Complete physical caller arm, literal STORE and caller restoration,
for arbitrary canonical data and every valid actual caller. -/
theorem store_command {d : Compact} {l : Layout} {q : Projection}
    {groups : Array Group} (all : allRegions d l q groups=true)
    (rl : BReadCall.linkCheck d groups=true) (sl : StoreBitBody.linkCheck l q groups=true)
    (sep : separateCheck l groups=true) (ck : CommandStatic.check d l q groups=true)
    (pc : RAMQuiet.pcAreaCheck d=true) (idleCheck : commandMarkerCheck l groups=true)
    (ram : ramCellsCheck l=true) (dig : digitsCheck l=true) (mrk : markerChecks l groups=true)
    (own : ramOwnCheck l=true) (base : 2912≤l.ramBase)
    (rom : Array Word) (s : State) (ha : s.addr<16) (bound : s.addr<s.mem.size)
    (j : Nat) (hj : j<(CommandStatic.group groups 1).callers.size) :
    let m:=CommandStatic.group groups 1
    let z : Config:=⟨CheckedRegion.shifted (oneBase m) (oneOut m) (CallMarker.callerEntry j),
      (canonical l rom s).toList⟩
    ∃ half, Segment d z (half+half)
      ⟨⟨oneOut m (j+2),(canonical l rom {s with mem:=s.mem.set! s.addr s.b}).toList⟩,half,half⟩ := by
  let m:=CommandStatic.group groups 1
  let z : Config:=⟨CheckedRegion.shifted (oneBase m) (oneOut m) (CallMarker.callerEntry j),
    (canonical l rom s).toList⟩
  have static := CommandStatic.sound ck 1 (by decide)
  have ln := static.2.2
  have li : oneOut m 1=actualPos l q (storeEntry shape) := ln.1
  have ret : actualPos l q (.exit 1)=CheckedRegion.shifted (oneBase m) (oneOut m)
      (CallMarker.scanEntry m.callers.size) := ln.2.1
  let P := canonicalExcept m l rom s
  let Q := canonicalExcept m l rom {s with mem:=s.mem.set! s.addr s.b}
  have body : ∀ x, x.pos=oneOut m 1 → armed m j x → P x →
      ∃ half y, meter (decode d) (half+half) x=some ⟨y,half,half⟩ ∧
        y.pos=actualPos l q (.exit 1) ∧ armed m j y ∧ Q y ∧
        RegionEmbedding.Visits (decode d) x (half+half) SafeSite := by
    intro x ent arm pre
    have allReady := command_frame_arm (m:=m) (x:=⟨x.pos,(canonical l rom s).toList⟩) (y:=x)
      pre 1 rfl ck (by decide) base (ramBits rom s) (fun i=>bit s.a i==1) (fun i=>bit s.b i==1)
      (canonical_ramReady ram rom s x.pos) (canonical_digits dig rom s x.pos)
      (canonical_writeMarkers mrk rom s x.pos) (canonical_readMarkers mrk rom s x.pos)
    obtain ⟨h,y,met,pos,dy,reads,writes,rdy,adr,fr,vis⟩ := StoreWordBody.store_word
      all rl sl sep ha (fun i=>bit s.a i==1) (fun i=>bit s.b i==1) (ramBits rom s) x
      (canonical_addressReady rom s) (ent.trans li) allReady.1 allReady.2.1
      allReady.2.2.2 allReady.2.2.1
    have outer : ∀ k, k<l.ramBase ∨ l.ramBase+7808≤k → y.state[k]?=x.state[k]? := by
      intro k out
      apply fr
      have rb0 : mem shape s.addr 0=360+8*s.addr := rfl
      have rb8 : mem shape s.addr 8=360+8*s.addr+8 := rfl
      rw [rb0,rb8]
      omega
    exact ⟨h,y,met,pos,armed_after_RAM ck 1 j (by decide) x y arm outer,
      canonical_store_except ram own rom s s.addr ha bound x y pre rdy outer,vis⟩
  obtain ⟨half,y,met,pos,idle,post,vis⟩ := wrap_spec_visits static.1 static.2.1
    j hj z P Q rfl (canonical_command_idle idleCheck 1 (by decide) rom s z.pos)
    (by intro k out; rfl) _ (by intro x y fr h; exact canonicalExcept_frame fr h)
    (by intro x y fr h; exact canonicalExcept_frame fr h) body ret
  have eq := canonicalExcept_close post idle (canonical_command_idle idleCheck 1 (by decide)
    rom {s with mem:=s.mem.set! s.addr s.b} y.pos)
  have seg := RAMQuiet.segment_of_visits pc met vis
  have yy : y=⟨oneOut m (j+2),(canonical l rom {s with mem:=s.mem.set! s.addr s.b}).toList⟩ := by
    rcases y with ⟨p,st⟩
    change p=oneOut m (j+2) at pos
    change st=_ at eq
    rw [pos,eq]
  rw [yy] at seg
  exact ⟨half,seg⟩

#print axioms store_command
end MarbleCore.CanonicalRAMCommand
